import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { createHmac } from "node:crypto";
import { sql } from "drizzle-orm";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";
import { fromMinorUnits } from "../src/utils/money.js";
import { newTicketCode } from "../src/utils/ticket-qr.js";

describe("event tickets", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    app = buildApp();
    await app.ready();
    if (hasDatabase && app.db) {
      await app.db.execute(
        sql`ALTER TABLE local_events ADD COLUMN IF NOT EXISTS ticket_price_minor integer NOT NULL DEFAULT 10000`,
      );
      await app.db.execute(sql`
        CREATE TABLE IF NOT EXISTS event_tickets (
          id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
          user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
          event_id uuid NOT NULL REFERENCES local_events(id) ON DELETE CASCADE,
          purchase_id uuid NOT NULL,
          quantity integer DEFAULT 1 NOT NULL,
          ticket_code varchar(32) NOT NULL,
          status varchar(32) DEFAULT 'PENDING' NOT NULL,
          amount numeric(12, 2) NOT NULL,
          provider_order_id varchar(128),
          provider_payment_id varchar(128),
          created_at timestamp with time zone DEFAULT now() NOT NULL,
          updated_at timestamp with time zone DEFAULT now() NOT NULL
        )
      `);
      await app.db.execute(
        sql`ALTER TABLE event_tickets ADD COLUMN IF NOT EXISTS purchase_id uuid`,
      );
      await app.db.execute(
        sql`UPDATE event_tickets SET purchase_id = id WHERE purchase_id IS NULL`,
      );
    }
  });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    await app.close();
  });

  async function loginCustomer(phoneSuffix: string) {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({ message: `9198222${phoneSuffix}`, type: "success" }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `tix-token-${phoneSuffix}`,
        phone: `98222${phoneSuffix}`,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    globalThis.fetch = originalFetch;
    return loginResponse.json() as { accessToken: string; user: { id: string } };
  }

  async function loginVendor() {
    const phone = `98765${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };
    await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: `Ticket Gate ${Date.now()}`,
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    return accessToken;
  }

  it("issues one scannable QR per attendee and validates the payload", async () => {
    if (!hasDatabase) return;

    const eventsResponse = await app.inject({ method: "GET", url: "/v1/events" });
    expect(eventsResponse.statusCode).toBe(200);
    const events = (eventsResponse.json() as { data: Array<{ id: string }> }).data;
    if (events.length === 0) return;

    const session = await loginCustomer("77011");
    const buy = await app.inject({
      method: "POST",
      url: `/v1/events/${events[0].id}/tickets`,
      headers: { authorization: `Bearer ${session.accessToken}` },
      payload: { quantity: 2 },
    });
    expect(buy.statusCode).toBe(200);
    const body = buy.json() as {
      captured: boolean;
      razorpayOrderId: string | null;
      amountMinor: number;
      tickets: Array<{
        id: string;
        ticketCode: string;
        qrPayload: string;
        quantity: number;
        status: string;
      }>;
    };
    expect(body.amountMinor).toBe(20000);
    expect(body.tickets).toHaveLength(2);
    expect(body.tickets[0]!.ticketCode).not.toBe(body.tickets[1]!.ticketCode);
    expect(body.tickets[0]!.qrPayload).not.toBe(body.tickets[1]!.qrPayload);
    expect(body.tickets.every((row) => row.quantity === 1)).toBe(true);

    if (!body.captured && body.razorpayOrderId) {
      const secret = process.env.RAZORPAY_KEY_SECRET ?? "";
      const signature = createHmac("sha256", secret)
        .update(`${body.razorpayOrderId}|pay_tix_test`)
        .digest("hex");
      const verify = await app.inject({
        method: "POST",
        url: "/v1/me/tickets/verify",
        headers: { authorization: `Bearer ${session.accessToken}` },
        payload: {
          razorpayOrderId: body.razorpayOrderId,
          razorpayPaymentId: "pay_tix_test",
          razorpaySignature: signature,
        },
      });
      expect(verify.statusCode).toBe(200);
      expect((verify.json() as { tickets: Array<{ status: string }> }).tickets).toHaveLength(2);
    }

    const vendorToken = await loginVendor();
    const firstScan = await app.inject({
      method: "POST",
      url: "/v1/tickets/scan",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: { payload: body.tickets[0]!.qrPayload },
    });
    expect(firstScan.statusCode).toBe(200);
    expect((firstScan.json() as { status: string }).status).toBe("USED");

    const secondScan = await app.inject({
      method: "POST",
      url: "/v1/tickets/scan",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: { payload: body.tickets[1]!.qrPayload },
    });
    expect(secondScan.statusCode).toBe(200);

    const replay = await app.inject({
      method: "POST",
      url: "/v1/tickets/scan",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: { payload: body.tickets[0]!.qrPayload },
    });
    expect(replay.statusCode).toBe(409);

    const bogus = await app.inject({
      method: "POST",
      url: "/v1/tickets/scan",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: { payload: "nw1.not-a-ticket.NWABCDEFGHIJ.ffffffff" },
    });
    expect(bogus.statusCode).toBe(400);
  }, 30_000);

  it("cancels unpaid tickets as CANCELLED and paid tickets as REFUNDED", async () => {
    if (!hasDatabase || !app.repos) return;

    const eventsResponse = await app.inject({ method: "GET", url: "/v1/events" });
    const events = (eventsResponse.json() as { data: Array<{ id: string }> }).data;
    if (events.length === 0) return;

    const session = await loginCustomer("77012");

    const pending = await app.repos.localEvent.createTicket({
      userId: session.user.id,
      eventId: events[0]!.id,
      purchaseId: crypto.randomUUID(),
      quantity: 1,
      ticketCode: newTicketCode(),
      status: "PENDING",
      amount: fromMinorUnits(10000),
      providerOrderId: `order_tix_pending_${Date.now()}`,
    });

    const unpaid = await app.inject({
      method: "POST",
      url: `/v1/me/tickets/${pending.id}/cancel`,
      headers: { authorization: `Bearer ${session.accessToken}` },
    });
    expect(unpaid.statusCode).toBe(200);
    expect((unpaid.json() as { status: string }).status).toBe("CANCELLED");

    let refundCalled = false;
    const previousFetch = globalThis.fetch;
    globalThis.fetch = (async (input, init) => {
      const url = String(input);
      if (url.includes("/refund")) {
        refundCalled = true;
        return new Response(JSON.stringify({ id: "rfnd_test", status: "processed" }), {
          status: 200,
        });
      }
      return previousFetch(input as RequestInfo, init);
    }) as typeof fetch;

    const buy = await app.inject({
      method: "POST",
      url: `/v1/events/${events[0]!.id}/tickets`,
      headers: { authorization: `Bearer ${session.accessToken}` },
      payload: { quantity: 1 },
    });
    expect(buy.statusCode).toBe(200);
    const paid = buy.json() as {
      captured: boolean;
      razorpayOrderId: string | null;
      tickets: Array<{ id: string; status: string }>;
    };
    let ticketId = paid.tickets[0]!.id;
    if (!paid.captured && paid.razorpayOrderId) {
      const secret = process.env.RAZORPAY_KEY_SECRET ?? "";
      const signature = createHmac("sha256", secret)
        .update(`${paid.razorpayOrderId}|pay_tix_refund`)
        .digest("hex");
      const verify = await app.inject({
        method: "POST",
        url: "/v1/me/tickets/verify",
        headers: { authorization: `Bearer ${session.accessToken}` },
        payload: {
          razorpayOrderId: paid.razorpayOrderId,
          razorpayPaymentId: "pay_tix_refund",
          razorpaySignature: signature,
        },
      });
      expect(verify.statusCode).toBe(200);
      ticketId = (verify.json() as { ticket: { id: string } }).ticket.id;
    }

    const refunded = await app.inject({
      method: "POST",
      url: `/v1/me/tickets/${ticketId}/cancel`,
      headers: { authorization: `Bearer ${session.accessToken}` },
    });
    globalThis.fetch = previousFetch;
    expect(refunded.statusCode).toBe(200);
    expect((refunded.json() as { status: string }).status).toBe("REFUNDED");
    if (process.env.RAZORPAY_KEY_SECRET) {
      expect(refundCalled).toBe(true);
    }
  }, 30_000);
});
