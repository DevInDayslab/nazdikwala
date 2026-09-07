import { describe, expect, it } from "bun:test";

import {
  fetchRazorpayPayment,
  razorpayRemotePaymentConfirmsOrder,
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
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const payment = await fetchRazorpayPayment(config, "pay_1", fetchImpl);
    expect(payment).toEqual({
      id: "pay_1",
      orderId: "order_1",
      status: "captured",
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
});
