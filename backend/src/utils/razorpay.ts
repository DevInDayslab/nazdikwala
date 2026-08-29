import { createHmac, timingSafeEqual } from "node:crypto";

export type RazorpayConfig = {
  keyId: string;
  keySecret: string;
  webhookSecret: string;
};

export function isRazorpayConfigured(config: RazorpayConfig): boolean {
  return Boolean(config.keyId && config.keySecret);
}

function basicAuthHeader(config: RazorpayConfig): string {
  const token = Buffer.from(`${config.keyId}:${config.keySecret}`).toString(
    "base64",
  );
  return `Basic ${token}`;
}

export async function createRazorpayProviderOrder(
  config: RazorpayConfig,
  input: {
    amountMinor: number;
    currency?: string;
    receipt: string;
    notes?: Record<string, string>;
  },
) {
  const response = await fetch("https://api.razorpay.com/v1/orders", {
    method: "POST",
    headers: {
      Authorization: basicAuthHeader(config),
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      amount: input.amountMinor,
      currency: input.currency ?? "INR",
      receipt: input.receipt,
      notes: input.notes,
    }),
  });

  const body = (await response.json()) as {
    id?: string;
    error?: { description?: string };
  };

  if (!response.ok || !body.id) {
    throw new Error(
      body.error?.description ?? "Failed to create Razorpay order",
    );
  }

  return body.id;
}

export async function createRazorpayRefund(
  config: RazorpayConfig,
  input: {
    paymentId: string;
    amountMinor: number;
    notes?: Record<string, string>;
  },
) {
  const response = await fetch(
    `https://api.razorpay.com/v1/payments/${input.paymentId}/refund`,
    {
      method: "POST",
      headers: {
        Authorization: basicAuthHeader(config),
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        amount: input.amountMinor,
        notes: input.notes,
      }),
    },
  );

  const body = (await response.json()) as {
    id?: string;
    status?: string;
    error?: { description?: string };
  };

  if (!response.ok || !body.id) {
    throw new Error(body.error?.description ?? "Failed to create Razorpay refund");
  }

  return {
    id: body.id,
    status: body.status ?? "processed",
  };
}

export function verifyRazorpayPaymentSignature(
  config: RazorpayConfig,
  input: {
    razorpayOrderId: string;
    razorpayPaymentId: string;
    razorpaySignature: string;
  },
): boolean {
  if (!config.keySecret) {
    return false;
  }

  const payload = `${input.razorpayOrderId}|${input.razorpayPaymentId}`;
  const expected = createHmac("sha256", config.keySecret)
    .update(payload)
    .digest("hex");

  return safeEqual(expected, input.razorpaySignature);
}

export function verifyRazorpayWebhookSignature(
  config: RazorpayConfig,
  rawBody: string,
  signature: string | undefined,
): boolean {
  if (!config.webhookSecret || !signature) {
    return false;
  }

  const expected = createHmac("sha256", config.webhookSecret)
    .update(rawBody)
    .digest("hex");

  return safeEqual(expected, signature);
}

function safeEqual(a: string, b: string): boolean {
  const left = Buffer.from(a);
  const right = Buffer.from(b);
  if (left.length !== right.length) {
    return false;
  }
  return timingSafeEqual(left, right);
}
