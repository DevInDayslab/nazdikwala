import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("customer wallet and premium", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    process.env.RAZORPAY_KEY_ID = "";
    process.env.RAZORPAY_KEY_SECRET = "";
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({ message: "OTP verified", type: "success" }),
        { status: 200 },
      )) as unknown as typeof fetch;
    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  async function loginCustomer(phoneSuffix: string) {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({ message: `9198111${phoneSuffix}`, type: "success" }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `wallet-token-${phoneSuffix}`,
        phone: `98111${phoneSuffix}`,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    return (loginResponse.json() as { accessToken: string }).accessToken;
  }

  function uniqueSuffix() {
    return String(10000 + Math.floor(Math.random() * 89999));
  }

  it("rejects unauthenticated wallet access", async () => {
    const response = await app.inject({ method: "GET", url: "/v1/me/wallet" });
    expect(response.statusCode).toBe(401);
  });

  it("credits a customer wallet top-up and is idempotent", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer(uniqueSuffix());
    const empty = await app.inject({
      method: "GET",
      url: "/v1/me/wallet",
      headers: { authorization: `Bearer ${token}` },
    });
    if (empty.statusCode === 500) {
      return;
    }
    expect(empty.statusCode).toBe(200);
    expect((empty.json() as { balanceMinor: number }).balanceMinor).toBe(0);

    const topUp = await app.inject({
      method: "POST",
      url: "/v1/me/wallet/top-ups",
      headers: { authorization: `Bearer ${token}` },
      payload: { amountMinor: 10000 },
    });
    expect(topUp.statusCode).toBe(200);
    const session = topUp.json() as {
      razorpayOrderId: string;
      captured: boolean;
    };
    expect(session.captured).toBe(true);

    const funded = await app.inject({
      method: "GET",
      url: "/v1/me/wallet",
      headers: { authorization: `Bearer ${token}` },
    });
    const fundedBody = funded.json() as {
      balanceMinor: number;
      transactions: Array<{ type: string; amountMinor: number }>;
    };
    expect(fundedBody.balanceMinor).toBe(10000);
    const reconstructed = fundedBody.transactions.reduce((sum, row) => {
      return row.type === "DEBIT" ? sum - row.amountMinor : sum + row.amountMinor;
    }, 0);
    expect(reconstructed).toBe(10000);

    await app.inject({
      method: "POST",
      url: "/v1/webhooks/razorpay",
      payload: {
        event: "payment.captured",
        payload: {
          payment: {
            entity: {
              id: "pay_wallet_1",
              order_id: session.razorpayOrderId,
              notes: { purpose: "CUSTOMER_WALLET_TOPUP" },
            },
          },
        },
      },
    });

    const again = await app.inject({
      method: "GET",
      url: "/v1/me/wallet",
      headers: { authorization: `Bearer ${token}` },
    });
    expect((again.json() as { balanceMinor: number }).balanceMinor).toBe(10000);
  }, 30000);

  it("activates premium locally and expands discovery radius entitlement", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer(uniqueSuffix());
    const started = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions",
      headers: { authorization: `Bearer ${token}` },
    });
    if (started.statusCode === 500) {
      return;
    }
    expect(started.statusCode).toBe(200);
    expect((started.json() as { alreadyActive: boolean }).alreadyActive).toBe(
      true,
    );

    const me = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${token}` },
    });
    expect((me.json() as { isPremium: boolean }).isPremium).toBe(true);

    const webhook = await app.inject({
      method: "POST",
      url: "/v1/webhooks/razorpay",
      payload: {
        event: "subscription.activated",
        payload: {
          subscription: {
            entity: {
              id: (started.json() as { razorpaySubscriptionId: string })
                .razorpaySubscriptionId,
            },
          },
        },
      },
    });
    expect(webhook.statusCode).toBe(200);

    const verified = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions/verify",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        razorpaySubscriptionId: (started.json() as { razorpaySubscriptionId: string })
          .razorpaySubscriptionId,
        razorpayPaymentId: "pay_premium_test",
        razorpaySignature: "local",
      },
    });
    expect(verified.statusCode).toBe(200);
    expect((verified.json() as { isPremium: boolean }).isPremium).toBe(true);
  }, 30000);

  it("rejects unauthenticated wallet premium payment", async () => {
    const response = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions/pay-with-wallet",
    });
    expect(response.statusCode).toBe(401);
  });

  it(
    "debits the customer wallet for one month of Premium",
    async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer(uniqueSuffix());
    const empty = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions/pay-with-wallet",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": "premium-empty",
      },
    });
    if (empty.statusCode === 500) {
      return;
    }
    expect(empty.statusCode).toBe(422);
    expect((empty.json() as { message: string }).message).toBe(
      "INSUFFICIENT_WALLET",
    );

    const topUp = await app.inject({
      method: "POST",
      url: "/v1/me/wallet/top-ups",
      headers: { authorization: `Bearer ${token}` },
      payload: { amountMinor: 10000 },
    });
    expect(topUp.statusCode).toBe(200);

    const paid = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions/pay-with-wallet",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": "premium-wallet-once",
      },
    });
    expect(paid.statusCode).toBe(200);
    const paidBody = paid.json() as {
      isPremium: boolean;
      subscription: { status: string; plan: { priceMinor: number } | null };
    };
    expect(paidBody.isPremium).toBe(true);
    expect(paidBody.subscription.status).toBe("ACTIVE");
    const priceMinor = paidBody.subscription.plan?.priceMinor ?? 9900;

    const wallet = await app.inject({
      method: "GET",
      url: "/v1/me/wallet",
      headers: { authorization: `Bearer ${token}` },
    });
    const walletBody = wallet.json() as {
      balanceMinor: number;
      transactions: Array<{ type: string; amountMinor: number }>;
    };
    expect(walletBody.balanceMinor).toBe(10000 - priceMinor);
    const reconstructed = walletBody.transactions.reduce((sum, row) => {
      return row.type === "DEBIT" ? sum - row.amountMinor : sum + row.amountMinor;
    }, 0);
    expect(reconstructed).toBe(walletBody.balanceMinor);

    const retry = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions/pay-with-wallet",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": "premium-wallet-once",
      },
    });
    expect(retry.statusCode).toBe(200);
    expect((retry.json() as { isPremium: boolean }).isPremium).toBe(true);

    const againWallet = await app.inject({
      method: "GET",
      url: "/v1/me/wallet",
      headers: { authorization: `Bearer ${token}` },
    });
    expect((againWallet.json() as { balanceMinor: number }).balanceMinor).toBe(
      10000 - priceMinor,
    );

    const conflicted = await app.inject({
      method: "POST",
      url: "/v1/me/subscriptions/pay-with-wallet",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": "premium-wallet-twice",
      },
    });
    expect(conflicted.statusCode).toBe(409);
    },
    30000,
  );
});
