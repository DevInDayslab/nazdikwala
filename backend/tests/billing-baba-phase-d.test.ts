import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { randomUUID } from "node:crypto";
import postgres from "postgres";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";
import { PARTNER_NONCE_HEADER } from "../src/middleware/partner-hmac.js";
import { signPartnerPayload } from "../src/utils/partner-hmac.js";
import { encryptIntegrationSecret } from "../src/utils/integration-credentials.js";
import { mapNwOrderStatusToBb } from "../src/utils/integration-order-status.js";
import { IntegrationOrderBridgeService } from "../src/services/integration-order-bridge.service.js";
import { IntegrationError } from "../src/utils/errors.js";
import {
  getRecordedWebhooks,
  installBillingBabaFetchMock,
  resetBillingBabaMock,
  setBillingBabaWebhookFailCode,
} from "../src/mocks/billing-baba-fetch-mock.js";
import { ensureIntegrationMigrations } from "./helpers/integration-migrations.js";

const TEST_CREDENTIALS_KEY = Buffer.alloc(32, 11).toString("base64");

describe("billing baba integration phase D status mapping", () => {
  it("maps NW statuses to BB online order statuses", () => {
    expect(mapNwOrderStatusToBb("PENDING_VENDOR_ACCEPTANCE", false)).toBe(
      "pending",
    );
    expect(mapNwOrderStatusToBb("CONFIRMED", false)).toBe("accepted");
    expect(mapNwOrderStatusToBb("CANCELLED", false)).toBe("rejected");
    expect(mapNwOrderStatusToBb("DELIVERED", true)).toBe("completed");
  });
});

describe("billing baba integration phase D", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  let integrationId = randomUUID();
  let vendorIntegrationId = randomUUID();
  let vendorId = randomUUID();
  let vendorBId = randomUUID();
  let productId = randomUUID();
  let bbItemId = randomUUID();
  let orderId = randomUUID();
  let customerUserId = randomUUID();
  let inboundSecret = "inbound-phase-d-secret";
  let tokenA = "";
  let tokenB = "";
  let ownerPhone = "";
  let ownerBPhone = "";
  let ownerAUserId = randomUUID();
  let ownerBUserId = randomUUID();

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    process.env.BILLING_BABA_API = "http://billing-baba.test/api/v1";
    process.env.BILLING_BABA_FETCH_MOCK = "1";
    process.env.INTEGRATION_CREDENTIALS_KEY = TEST_CREDENTIALS_KEY;
    process.env.INTEGRATION_OUTBOX_BACKOFF_MAX_MS = "1000";
    process.env.INTEGRATION_ORDER_OUTBOX_GRACE_MS = "0";
    globalThis.fetch = installBillingBabaFetchMock(
      process.env.BILLING_BABA_API!,
    ) as unknown as typeof fetch;

    if (hasDatabase && process.env.DATABASE_URL) {
      const client = postgres(process.env.DATABASE_URL, { max: 1 });
      await ensureIntegrationMigrations(client);
      integrationId = randomUUID();
      vendorIntegrationId = randomUUID();
      vendorId = randomUUID();
      vendorBId = randomUUID();
      productId = randomUUID();
      bbItemId = randomUUID();
      orderId = randomUUID();
      customerUserId = randomUUID();
      ownerPhone = `9${String(Date.now()).slice(-9)}`;
      ownerBPhone = `9${String(Date.now() + 2).slice(-9)}`;

      ownerAUserId = randomUUID();
      ownerBUserId = randomUUID();
      await client`
        INSERT INTO users (id, role, phone, is_active) VALUES
          (${customerUserId}, 'CUSTOMER', ${`8${Date.now()}`.slice(-10)}, true),
          (${ownerAUserId}, 'VENDOR', ${ownerPhone}, true),
          (${ownerBUserId}, 'VENDOR', ${ownerBPhone}, true)
      `;
      await client`
        INSERT INTO vendors (
          id, owner_user_id, name, unique_nazdikwala_id, vendor_kind,
          latitude, longitude, locality
        ) VALUES
          (${vendorId}, ${ownerAUserId}, 'D Shop A', ${`DA${Date.now()}`}, 'SHOP', 23.25, 77.41, 'T'),
          (${vendorBId}, ${ownerBUserId}, 'D Shop B', ${`DB${Date.now()}`}, 'SHOP', 23.25, 77.41, 'T')
      `;
      await client`
        INSERT INTO products (id, vendor_id, name, price, mrp, is_active)
        VALUES (${productId}, ${vendorId}, 'Item', '50.00', '60.00', true)
      `;
      await client`
        INSERT INTO vendor_integrations (
          id, vendor_id, provider, status, settings, integration_id,
          inbound_partner_secret_ciphertext, outbound_partner_secret_ciphertext,
          billing_baba_business_id
        ) VALUES (
          ${vendorIntegrationId}, ${vendorId}, 'BILLING_BABA', 'CONNECTED',
          '{}'::jsonb, ${integrationId},
          ${encryptIntegrationSecret(inboundSecret, TEST_CREDENTIALS_KEY, { aad: integrationId })},
          ${encryptIntegrationSecret("outbound", TEST_CREDENTIALS_KEY, { aad: integrationId })},
          ${randomUUID()}
        )
      `;
      await client`
        INSERT INTO integration_entity_mappings (
          id, integration_id, vendor_integration_id, entity_type,
          nazdikwala_product_id, billing_baba_item_id, mapping_status, metadata
        ) VALUES (
          ${randomUUID()}, ${integrationId}, ${vendorIntegrationId}, 'PRODUCT_ITEM',
          ${productId}, ${bbItemId}, 'ACTIVE', '{}'::jsonb
        )
      `;
      await client`
        INSERT INTO orders (
          id, order_number, user_id, vendor_id, payment_mode, payment_status,
          order_status, fulfillment_type, subtotal, tax_amount, delivery_fee,
          platform_fee, discount_amount, total_amount
        ) VALUES (
          ${orderId}, ${`NW-T-D-${Date.now()}`}, ${customerUserId}, ${vendorId},
          'COD', 'PENDING', 'PENDING_VENDOR_ACCEPTANCE', 'VENDOR_DELIVERY',
          '100.00', '0', '10.00', '0', '0', '110.00'
        )
      `;
      await client`
        INSERT INTO order_items (
          id, order_id, product_id, product_name_snapshot, quantity,
          unit_price, mrp, line_total
        ) VALUES (
          ${randomUUID()}, ${orderId}, ${productId}, 'Item', 2,
          '50.00', '60.00', '100.00'
        )
      `;
      await client.end();
    }

    app = buildApp();
    await app.ready();

    if (hasDatabase) {
      const verifyA = await app.inject({
        method: "POST",
        url: "/v1/auth/vendor/otp/verify",
        payload: { phone: ownerPhone, otp: "123456" },
      });
      const verifyB = await app.inject({
        method: "POST",
        url: "/v1/auth/vendor/otp/verify",
        payload: { phone: ownerBPhone, otp: "123456" },
      });
      tokenA = (verifyA.json() as { accessToken: string }).accessToken;
      tokenB = (verifyB.json() as { accessToken: string }).accessToken;
      const subA = JSON.parse(
        Buffer.from(tokenA.split(".")[1]!, "base64url").toString("utf8"),
      ).sub;
      const subB = JSON.parse(
        Buffer.from(tokenB.split(".")[1]!, "base64url").toString("utf8"),
      ).sub;
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await client`UPDATE vendors SET owner_user_id = ${subA} WHERE id = ${vendorId}`;
      await client`UPDATE vendors SET owner_user_id = ${subB} WHERE id = ${vendorBId}`;
      await client.end();
    }
  }, { timeout: 120_000 });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    resetBillingBabaMock();
    if (app) await app.close();
  });

  function signedOrderWebhook(body: Record<string, unknown>) {
    const raw = JSON.stringify(body);
    const { timestamp, signature, nonce } = signPartnerPayload(
      inboundSecret,
      raw,
    );
    return {
      raw,
      headers: {
        "content-type": "application/json",
        "x-integration-timestamp": timestamp,
        "x-integration-signature": signature,
        [PARTNER_NONCE_HEADER]: nonce,
        "x-integration-integration-id": integrationId,
      },
    };
  }

  it("idempotent re-send of the same order outbox row", async () => {
    if (!hasDatabase) return;
    const key = `order:${orderId}:PENDING_VENDOR_ACCEPTANCE`;
    const envelope = { schema_version: 1, event_type: "sync.order.marketplace_created" };
    const first = await app.services!.integrationOutbox.enqueueOrderWebhook({
      integrationId,
      vendorIntegrationId,
      envelope,
      idempotencyKey: key,
    });
    const second = await app.services!.integrationOutbox.enqueueOrderWebhook({
      integrationId,
      vendorIntegrationId,
      envelope,
      idempotencyKey: key,
    });
    expect(first.created).toBe(true);
    expect(second.created).toBe(false);
    expect(second.row.id).toBe(first.row.id);
  });

  it(
    "BB down then recovery retries outbox until SENT",
    async () => {
    if (!hasDatabase) return;
    resetBillingBabaMock();
    setBillingBabaWebhookFailCode("503");
    const movementId = randomUUID();
    await app.services!.integrationOutbox.enqueueOrderWebhook({
      integrationId,
      vendorIntegrationId,
      envelope: { ping: true },
      idempotencyKey: `recovery:${movementId}`,
    });
    await app.services!.integrationOutbox.processPending(5);
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    let rows = await client`
      SELECT status, attempts FROM integration_outbound_deliveries
      WHERE idempotency_key = ${`recovery:${movementId}`}
    `;
    expect(rows[0]?.status).toBe("PENDING");
    expect(Number(rows[0]?.attempts)).toBeGreaterThan(0);
    setBillingBabaWebhookFailCode(null);
    await app.services!.integrationOutbox.processPending(5);
    rows = await client`
      SELECT status FROM integration_outbound_deliveries
      WHERE idempotency_key = ${`recovery:${movementId}`}
    `;
    await client.end();
    expect(rows[0]?.status).toBe("SENT");
    expect(getRecordedWebhooks().length).toBeGreaterThan(0);
  },
    { timeout: 60_000 },
  );

  it(
    "duplicate and out-of-order BB order webhooks dedupe by event_id",
    async () => {
    if (!hasDatabase) return;
    const eventId = randomUUID();
    const payload = {
      schema_version: 1,
      event_id: eventId,
      event_type: "billing_baba.online_order.status_updated",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: { nazdikwala_order_id: orderId, status: "accepted" },
    };
    const signed = signedOrderWebhook(payload);
    const first = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: signed.headers,
      payload: signed.raw,
    });
    const signed2 = signedOrderWebhook({ ...payload, event_id: eventId });
    const second = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: signed2.headers,
      payload: signed2.raw,
    });
    expect(first.statusCode).toBe(202);
    expect(second.statusCode).toBe(202);
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    const events = await client`
      SELECT count(*)::int AS c FROM integration_events
      WHERE integration_id = ${integrationId} AND event_id = ${eventId}
    `;
    await client.end();
    expect(events[0]?.c).toBe(1);
  },
    { timeout: 60_000 },
  );

  it("enforces one invoice per order via unique constraint", async () => {
    if (!hasDatabase) return;
    await app.repos!.integrationOps.insertInvoiceMapping({
      integrationId,
      vendorIntegrationId,
      nazdikwalaOrderId: orderId,
      metadata: { document_number: "INV-1" },
    });
    let rejected = false;
    try {
      await app.repos!.integrationOps.insertInvoiceMapping({
        integrationId,
        vendorIntegrationId,
        nazdikwalaOrderId: orderId,
        metadata: { document_number: "INV-2" },
      });
    } catch {
      rejected = true;
    }
    expect(rejected).toBe(true);
  });

  it("finalize guard returns UNMAPPED_ORDER_LINE when lines not ACTIVE", () => {
    const bridge = new IntegrationOrderBridgeService(
      app.repos!,
      app.services!.integrationOutbox,
    );
    expect(() =>
      bridge.linesFinalizeGuard([
        { mapping_status: "UNMAPPED", billing_baba_item_id: null },
      ]),
    ).toThrow();
    try {
      bridge.linesFinalizeGuard([
        { mapping_status: "UNMAPPED", billing_baba_item_id: null },
      ]);
    } catch (error) {
      expect(error).toBeInstanceOf(IntegrationError);
      expect((error as IntegrationError).code).toBe("UNMAPPED_ORDER_LINE");
    }
  });

  async function seedActiveReservationForOrder(
    targetOrderId: string,
  ): Promise<string> {
    const reservationId = randomUUID();
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    await client`
      INSERT INTO integration_marketplace_reservations (
        id, integration_id, vendor_id, product_id, quantity, order_id,
        status, expires_at, idempotency_key
      ) VALUES (
        ${reservationId}, ${integrationId}, ${vendorId}, ${productId}, '1.0000',
        ${targetOrderId}, 'ACTIVE', ${new Date(Date.now() + 60_000)}, ${randomUUID()}
      )
    `;
    await client.end();
    return reservationId;
  }

  async function reservationStatus(reservationId: string) {
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    const row = await client`
      SELECT status FROM integration_marketplace_reservations WHERE id = ${reservationId}
    `;
    await client.end();
    return row[0]?.status as string | undefined;
  }

  it(
    "releases reservations on cancel via order bridge",
    async () => {
    if (!hasDatabase) return;
    const reservationId = await seedActiveReservationForOrder(orderId);
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    await client`
      UPDATE orders SET order_status = 'CANCELLED' WHERE id = ${orderId}
    `;
    await client.end();
    await app.services!.integrationOrderBridge.onOrderChanged(orderId);
    expect(await reservationStatus(reservationId)).toBe("RELEASED");
  },
    { timeout: 60_000 },
  );

  it(
    "releases reservations on reject via order bridge",
    async () => {
      if (!hasDatabase) return;
      const rejectOrderId = randomUUID();
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await client`
        INSERT INTO orders (
          id, order_number, user_id, vendor_id, payment_mode, payment_status,
          order_status, fulfillment_type, subtotal, tax_amount, delivery_fee,
          platform_fee, discount_amount, total_amount
        ) VALUES (
          ${rejectOrderId}, ${`NW-REJ-${Date.now()}`}, ${customerUserId}, ${vendorId},
          'COD', 'PENDING', 'REJECTED', 'VENDOR_DELIVERY',
          '100.00', '0', '10.00', '0', '0', '110.00'
        )
      `;
      await client.end();
      const reservationId = await seedActiveReservationForOrder(rejectOrderId);
      await app.services!.integrationOrderBridge.onOrderChanged(rejectOrderId);
      expect(await reservationStatus(reservationId)).toBe("RELEASED");
    },
    { timeout: 60_000 },
  );

  it(
    "releases reservations on expire via order bridge",
    async () => {
      if (!hasDatabase) return;
      const expiredOrderId = randomUUID();
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await client`
        INSERT INTO orders (
          id, order_number, user_id, vendor_id, payment_mode, payment_status,
          order_status, fulfillment_type, subtotal, tax_amount, delivery_fee,
          platform_fee, discount_amount, total_amount
        ) VALUES (
          ${expiredOrderId}, ${`NW-EXP-${Date.now()}`}, ${customerUserId}, ${vendorId},
          'COD', 'PENDING', 'EXPIRED', 'VENDOR_DELIVERY',
          '100.00', '0', '10.00', '0', '0', '110.00'
        )
      `;
      await client.end();
      const reservationId = await seedActiveReservationForOrder(expiredOrderId);
      await app.services!.integrationOrderBridge.onOrderChanged(expiredOrderId);
      expect(await reservationStatus(reservationId)).toBe("RELEASED");
    },
    { timeout: 60_000 },
  );

  it(
    "expires overdue ACTIVE reservations via maintenance sweep",
    async () => {
      if (!hasDatabase) return;
      const reservationId = randomUUID();
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await client`
        INSERT INTO integration_marketplace_reservations (
          id, integration_id, vendor_id, product_id, quantity, order_id,
          status, expires_at, idempotency_key
        ) VALUES (
          ${reservationId}, ${integrationId}, ${vendorId}, ${productId}, '1.0000',
          ${orderId}, 'ACTIVE', ${new Date(Date.now() - 60_000)}, ${randomUUID()}
        )
      `;
      await client.end();
      const count = await app.repos!.integrationOps.expireReservationsBefore(
        new Date(),
      );
      expect(count).toBeGreaterThanOrEqual(1);
      expect(await reservationStatus(reservationId)).toBe("EXPIRED");
    },
    { timeout: 60_000 },
  );

  it(
    "sends movement_intent_requested exactly once per invoice duplicate event",
    async () => {
    if (!hasDatabase) return;
    const movementOrderId = randomUUID();
    const clientSetup = postgres(process.env.DATABASE_URL!, { max: 1 });
    await clientSetup`
      INSERT INTO orders (
        id, order_number, user_id, vendor_id, payment_mode, payment_status,
        order_status, fulfillment_type, subtotal, tax_amount, delivery_fee,
        platform_fee, discount_amount, total_amount
      ) VALUES (
        ${movementOrderId}, ${`NW-MOV-${Date.now()}`}, ${customerUserId}, ${vendorId},
        'COD', 'PENDING', 'CONFIRMED', 'VENDOR_DELIVERY',
        '100.00', '0', '10.00', '0', '0', '110.00'
      )
    `;
    await clientSetup`
      INSERT INTO order_items (
        id, order_id, product_id, product_name_snapshot, quantity,
        unit_price, mrp, line_total
      ) VALUES (
        ${randomUUID()}, ${movementOrderId}, ${productId}, 'Item', 1,
        '50.00', '60.00', '50.00'
      )
    `;
    await clientSetup.end();
    const eventId = randomUUID();
    const invoiceBody = {
      schema_version: 1,
      event_id: eventId,
      event_type: "sync.invoice.created",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: {
        nazdikwala_order_id: movementOrderId,
        billing_baba_sales_document_id: randomUUID(),
        document_number: "INV-X",
        invoice_status: "finalized",
      },
    };
    const signed = signedOrderWebhook(invoiceBody);
    await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: signed.headers,
      payload: signed.raw,
    });
    const signedDup = signedOrderWebhook({ ...invoiceBody, event_id: eventId });
    await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: signedDup.headers,
      payload: signedDup.raw,
    });
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    const movements = await client`
      SELECT count(*)::int AS c FROM integration_outbound_deliveries
      WHERE integration_id = ${integrationId} AND kind = 'MOVEMENT_INTENT'
        AND idempotency_key LIKE ${"movement:" + movementOrderId + "%"}
    `;
    await client.end();
    expect(movements[0]?.c).toBe(1);
  },
    { timeout: 60_000 },
  );

  it("vendor B cannot read vendor A order billing-baba ref", async () => {
    if (!hasDatabase) return;
    const res = await app.inject({
      method: "GET",
      url: `/v1/vendors/me/orders/${orderId}/billing-baba`,
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(res.statusCode).toBe(404);
  });

  it("vendor B cannot release vendor A marketplace reservation", async () => {
    if (!hasDatabase) return;
    const reservationId = await seedActiveReservationForOrder(orderId);
    const res = await app.inject({
      method: "POST",
      url: `/v1/vendors/me/integrations/billing-baba/reservations/${reservationId}/release`,
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(res.statusCode).toBe(404);
    expect(await reservationStatus(reservationId)).toBe("ACTIVE");
  });

  it("rejects bad HMAC on billing-baba orders webhook", async () => {
    if (!hasDatabase) return;
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: {
        "content-type": "application/json",
        "x-integration-timestamp": String(Math.floor(Date.now() / 1000)),
        "x-integration-signature": "00".repeat(32),
        [PARTNER_NONCE_HEADER]: randomUUID(),
        "x-integration-integration-id": integrationId,
      },
      payload: JSON.stringify({ schema_version: 1 }),
    });
    expect(res.statusCode).toBe(401);
  });

  it("rejects replayed nonce on billing-baba orders webhook", async () => {
    if (!hasDatabase) return;
    const body = {
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "sync.invoice.created",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: { nazdikwala_order_id: orderId },
    };
    const raw = JSON.stringify(body);
    const { timestamp, signature, nonce } = signPartnerPayload(inboundSecret, raw);
    const headers = {
      "content-type": "application/json",
      "x-integration-timestamp": timestamp,
      "x-integration-signature": signature,
      [PARTNER_NONCE_HEADER]: nonce,
      "x-integration-integration-id": integrationId,
    };
    const first = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers,
      payload: raw,
    });
    expect(first.statusCode).toBe(202);
    const replay = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers,
      payload: raw,
    });
    expect(replay.statusCode).toBe(401);
    expect((replay.json() as { code: string }).code).toBe("INTEGRATION_NONCE_REPLAY");
  });

  it("rejects billing-baba orders webhook when inbound credential is revoked", async () => {
    if (!hasDatabase) return;
    const row = await app.repos!.integration.findByIntegrationId(integrationId);
    expect(row).toBeTruthy();
    await app.repos!.integration.updateById(row!.id, {
      inboundPartnerSecretRevokedAt: new Date(),
    });
    const body = {
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "sync.invoice.created",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: { nazdikwala_order_id: orderId },
    };
    const raw = JSON.stringify(body);
    const { timestamp, signature, nonce } = signPartnerPayload(inboundSecret, raw);
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: {
        "content-type": "application/json",
        "x-integration-timestamp": timestamp,
        "x-integration-signature": signature,
        [PARTNER_NONCE_HEADER]: nonce,
        "x-integration-integration-id": integrationId,
      },
      payload: raw,
    });
    expect(res.statusCode).toBe(401);
    await app.repos!.integration.updateById(row!.id, {
      inboundPartnerSecretRevokedAt: null,
    });
  });

  it(
    "ignores late BB accepted when NW order is already COMPLETED",
    async () => {
    if (!hasDatabase) return;
    const sql = postgres(process.env.DATABASE_URL!, { max: 1 });
    await sql`
      UPDATE orders SET order_status = 'COMPLETED', completed_at = now()
      WHERE id = ${orderId}
    `;
    await sql.end();

    const body = {
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "billing_baba.online_order.status_updated",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: {
        nazdikwala_order_id: orderId,
        status: "accepted",
      },
    };
    const raw = JSON.stringify(body);
    const { timestamp, signature, nonce } = signPartnerPayload(inboundSecret, raw);
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/orders",
      headers: {
        "content-type": "application/json",
        "x-integration-timestamp": timestamp,
        "x-integration-signature": signature,
        [PARTNER_NONCE_HEADER]: nonce,
        "x-integration-integration-id": integrationId,
      },
      payload: raw,
    });
    expect(res.statusCode).toBe(202);
    const order = await app.repos!.order.findById(orderId);
    expect(order?.orderStatus).toBe("COMPLETED");
    },
    { timeout: 30_000 },
  );

  it(
    "ignores late BB rejected when NW order is already DELIVERED",
    async () => {
      if (!hasDatabase) return;
      const sql = postgres(process.env.DATABASE_URL!, { max: 1 });
      await sql`
      UPDATE orders SET order_status = 'DELIVERED', delivered_at = now()
      WHERE id = ${orderId}
    `;
      await sql.end();

      const body = {
        schema_version: 1,
        event_id: randomUUID(),
        event_type: "billing_baba.online_order.status_updated",
        integration_id: integrationId,
        occurred_at: new Date().toISOString(),
        data: {
          nazdikwala_order_id: orderId,
          status: "rejected",
        },
      };
      const raw = JSON.stringify(body);
      const { timestamp, signature, nonce } = signPartnerPayload(
        inboundSecret,
        raw,
      );
      const res = await app.inject({
        method: "POST",
        url: "/v1/webhooks/billing-baba/orders",
        headers: {
          "content-type": "application/json",
          "x-integration-timestamp": timestamp,
          "x-integration-signature": signature,
          [PARTNER_NONCE_HEADER]: nonce,
          "x-integration-integration-id": integrationId,
        },
        payload: raw,
      });
      expect(res.statusCode).toBe(202);
      const order = await app.repos!.order.findById(orderId);
      expect(order?.orderStatus).toBe("DELIVERED");
    },
    { timeout: 30_000 },
  );

  it(
    "maintenance sweep recovers missing order outbox without duplicates",
    async () => {
      if (!hasDatabase) return;
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await client`
        DELETE FROM integration_entity_mappings
        WHERE nazdikwala_order_id = ${orderId}
          AND entity_type = 'ORDER'
          AND integration_id = ${integrationId}
      `;
      await client`
        DELETE FROM integration_outbound_deliveries
        WHERE integration_id = ${integrationId}
          AND payload->'data'->>'external_order_id' = ${orderId}
      `;
      await client.end();
      await app.services!.integrationMaintenance.sweepMissingOrderOutbox();
      const countRows = async () => {
        const c = postgres(process.env.DATABASE_URL!, { max: 1 });
        const rows = await c`
          SELECT id FROM integration_outbound_deliveries
          WHERE integration_id = ${integrationId}
            AND payload->'data'->>'external_order_id' = ${orderId}
        `;
        await c.end();
        return rows.length;
      };
      const afterFirst = await countRows();
      expect(afterFirst).toBeGreaterThan(0);
      await app.services!.integrationMaintenance.sweepMissingOrderOutbox();
      const afterSecond = await countRows();
      expect(afterSecond).toBe(afterFirst);
    },
    { timeout: 60_000 },
  );

  it(
    "applies BB rejected in PENDING and releases reservations",
    async () => {
      if (!hasDatabase) return;
      const rejectPendingOrderId = randomUUID();
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await client`
        INSERT INTO orders (
          id, order_number, user_id, vendor_id, payment_mode, payment_status,
          order_status, fulfillment_type, subtotal, tax_amount, delivery_fee,
          platform_fee, discount_amount, total_amount
        ) VALUES (
          ${rejectPendingOrderId}, ${`NW-PEND-${Date.now()}`}, ${customerUserId}, ${vendorId},
          'COD', 'PENDING', 'PENDING_VENDOR_ACCEPTANCE', 'VENDOR_DELIVERY',
          '100.00', '0', '10.00', '0', '0', '110.00'
        )
      `;
      await client.end();
      const reservationId =
        await seedActiveReservationForOrder(rejectPendingOrderId);

      const body = {
        schema_version: 1,
        event_id: randomUUID(),
        event_type: "billing_baba.online_order.status_updated",
        integration_id: integrationId,
        occurred_at: new Date().toISOString(),
        data: {
          nazdikwala_order_id: rejectPendingOrderId,
          status: "rejected",
        },
      };
      const raw = JSON.stringify(body);
      const { timestamp, signature, nonce } = signPartnerPayload(
        inboundSecret,
        raw,
      );
      const res = await app.inject({
        method: "POST",
        url: "/v1/webhooks/billing-baba/orders",
        headers: {
          "content-type": "application/json",
          "x-integration-timestamp": timestamp,
          "x-integration-signature": signature,
          [PARTNER_NONCE_HEADER]: nonce,
          "x-integration-integration-id": integrationId,
        },
        payload: raw,
      });
      expect(res.statusCode).toBe(202);
      const order = await app.repos!.order.findById(rejectPendingOrderId);
      expect(order?.orderStatus).toBe("REJECTED");
      expect(await reservationStatus(reservationId)).toBe("RELEASED");
    },
    { timeout: 60_000 },
  );

  it(
    "BB webhook 404 schedules peer-not-ready retry then terminal PEER_NOT_READY",
    async () => {
      if (!hasDatabase) return;
      app.config.integrationOutboxPeerNotReadyMaxAttempts = 2;
      app.config.integrationOutboxPeerNotReadyBackoffMs = 0;
      resetBillingBabaMock();
      setBillingBabaWebhookFailCode("404");
      const key = `peer404:${randomUUID()}`;
      await app.services!.integrationOutbox.enqueueOrderWebhook({
        integrationId,
        vendorIntegrationId,
        envelope: { ping: true },
        idempotencyKey: key,
      });
      await app.services!.integrationOutbox.processPending(5);
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      let rows = await client`
        SELECT status, last_error_code, attempts FROM integration_outbound_deliveries
        WHERE idempotency_key = ${key}
      `;
      expect(rows[0]?.status).toBe("PENDING");
      expect(Number(rows[0]?.attempts)).toBe(1);
      await client`
        UPDATE integration_outbound_deliveries
        SET next_retry_at = now()
        WHERE idempotency_key = ${key}
      `;
      await app.services!.integrationOutbox.processPending(5);
      rows = await client`
        SELECT status, last_error_code FROM integration_outbound_deliveries
        WHERE idempotency_key = ${key}
      `;
      expect(rows[0]?.status).toBe("PEER_NOT_READY");
      expect(rows[0]?.last_error_code).toBe("PEER_NOT_READY");
      await client.end();
    },
    { timeout: 60_000 },
  );

  it(
    "requeue peer-not-ready outbox is idempotent",
    async () => {
      if (!hasDatabase) return;
      app.config.integrationOutboxPeerNotReadyMaxAttempts = 1;
      app.config.integrationOutboxPeerNotReadyBackoffMs = 0;
      resetBillingBabaMock();
      setBillingBabaWebhookFailCode("404");
      const key = `requeue:${randomUUID()}`;
      await app.services!.integrationOutbox.enqueueOrderWebhook({
        integrationId,
        vendorIntegrationId,
        envelope: { ping: true },
        idempotencyKey: key,
      });
      await app.services!.integrationOutbox.processPending(5);
      const first =
        await app.services!.integrationOutbox.requeuePeerNotReadyDeliveries();
      expect(first.requeued).toBeGreaterThanOrEqual(1);
      setBillingBabaWebhookFailCode(null);
      await app.services!.integrationOutbox.processPending(5);
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      const rows = await client`
        SELECT status FROM integration_outbound_deliveries
        WHERE idempotency_key = ${key}
      `;
      expect(rows[0]?.status).toBe("SENT");
      const second =
        await app.services!.integrationOutbox.requeuePeerNotReadyDeliveries();
      expect(second.requeued).toBe(0);
      await client.end();
    },
    { timeout: 60_000 },
  );
});
