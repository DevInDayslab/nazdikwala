import { createHmac } from "node:crypto";
import { describe, expect, it } from "bun:test";

import {
  fetchRazorpayCapturedPaymentForOrder,
  fetchRazorpayPayment,
  razorpayRemotePaymentConfirmsOrder,
  razorpaySubscriptionConfirmsActivation,
  verifyRazorpaySubscriptionSignature,
} from "../src/utils/razorpay.js";

const config = {
  keyId: "rzp_test_key",
  keySecret: "secret",
  webhookSecret: "",
};

describe("razorpay remote payment confirmation", () => {
  it("accepts captured or authorized payments for the provider order", () => {
    expect(
      razorpayRemotePaymentConfirmsOrder(
        { id: "pay_1", orderId: "order_1", status: "captured" },
        "order_1",
      ),
    ).toBe(true);
    expect(
      razorpayRemotePaymentConfirmsOrder(
        { id: "pay_1", orderId: "order_1", status: "authorized" },
        "order_1",
      ),
    ).toBe(true);
  });

  it("rejects the wrong order or a failed payment", () => {
    expect(
      razorpayRemotePaymentConfirmsOrder(
        { id: "pay_1", orderId: "order_other", status: "captured" },
        "order_1",
      ),
    ).toBe(false);
    expect(
      razorpayRemotePaymentConfirmsOrder(
        { id: "pay_1", orderId: "order_1", status: "failed" },
        "order_1",
      ),
    ).toBe(false);
  });

  it("fetches a payment and maps Razorpay fields", async () => {
    const fetchImpl = (async () =>
      new Response(
        JSON.stringify({
          id: "pay_1",
          order_id: "order_1",
          status: "captured",
          amount: 10000,
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const payment = await fetchRazorpayPayment(config, "pay_1", fetchImpl);
    expect(payment).toEqual({
      id: "pay_1",
      orderId: "order_1",
      status: "captured",
      amountMinor: 10000,
    });
    expect(razorpayRemotePaymentConfirmsOrder(payment!, "order_1")).toBe(true);
  });

  it("returns null when signature-less fetch cannot load the payment", async () => {
    const fetchImpl = (async () =>
      new Response(JSON.stringify({ error: { description: "missing" } }), {
        status: 400,
      })) as unknown as typeof fetch;

    expect(await fetchRazorpayPayment(config, "pay_missing", fetchImpl)).toBe(
      null,
    );
    expect(await fetchRazorpayPayment(config, "  ")).toBe(null);
  });

  it("picks a captured payment for a Razorpay order", async () => {
    const fetchImpl = (async () =>
      new Response(
        JSON.stringify({
          items: [
            {
              id: "pay_failed",
              order_id: "order_1",
              status: "failed",
              amount: 10000,
            },
            {
              id: "pay_ok",
              order_id: "order_1",
              status: "captured",
              amount: 10000,
            },
          ],
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const payment = await fetchRazorpayCapturedPaymentForOrder(
      config,
      "order_1",
      fetchImpl,
    );
    expect(payment).toEqual({
      id: "pay_ok",
      orderId: "order_1",
      status: "captured",
      amountMinor: 10000,
    });
  });
});

describe("razorpay subscription confirmation", () => {
  it("accepts authenticated or active subscriptions", () => {
    expect(
      razorpaySubscriptionConfirmsActivation({
        id: "sub_1",
        status: "authenticated",
      }),
    ).toBe(true);
    expect(
      razorpaySubscriptionConfirmsActivation({
        id: "sub_1",
        status: "active",
      }),
    ).toBe(true);
    expect(
      razorpaySubscriptionConfirmsActivation({
        id: "sub_1",
        status: "created",
      }),
    ).toBe(false);
  });

  it("verifies payment_id|subscription_id HMAC", () => {
    const signature = createHmac("sha256", config.keySecret)
      .update("pay_1|sub_1")
      .digest("hex");
    expect(
      verifyRazorpaySubscriptionSignature(config, {
        razorpaySubscriptionId: "sub_1",
        razorpayPaymentId: "pay_1",
        razorpaySignature: signature,
      }),
    ).toBe(true);
    expect(
      verifyRazorpaySubscriptionSignature(config, {
        razorpaySubscriptionId: "sub_other",
        razorpayPaymentId: "pay_1",
        razorpaySignature: signature,
      }),
    ).toBe(false);
  });
});
