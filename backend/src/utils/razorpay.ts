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
    signal: AbortSignal.timeout(8000),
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

export async function createRazorpayPlan(
  config: RazorpayConfig,
  input: {
    name: string;
    amountMinor: number;
    period: "monthly" | "yearly";
    description?: string;
  },
) {
  const response = await fetch("https://api.razorpay.com/v1/plans", {
    method: "POST",
    headers: {
      Authorization: basicAuthHeader(config),
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      period: input.period,
      interval: 1,
      item: {
        name: input.name,
        amount: input.amountMinor,
        currency: "INR",
        description: input.description,
      },
    }),
  });

  const body = (await response.json()) as {
    id?: string;
    error?: { description?: string };
  };

  if (!response.ok || !body.id) {
    throw new Error(body.error?.description ?? "Failed to create Razorpay plan");
  }

  return body.id;
}

export async function createRazorpaySubscription(
  config: RazorpayConfig,
  input: {
    planId: string;
    notes?: Record<string, string>;
  },
) {
  const response = await fetch("https://api.razorpay.com/v1/subscriptions", {
    method: "POST",
    headers: {
      Authorization: basicAuthHeader(config),
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      plan_id: input.planId,
      total_count: 12,
      customer_notify: 1,
      notes: input.notes,
    }),
  });

  const body = (await response.json()) as {
    id?: string;
    error?: { description?: string };
  };

  if (!response.ok || !body.id) {
    throw new Error(
      body.error?.description ?? "Failed to create Razorpay subscription",
    );
  }

  return body.id;
}

export async function cancelRazorpaySubscription(
  config: RazorpayConfig,
  subscriptionId: string,
) {
  const response = await fetch(
    `https://api.razorpay.com/v1/subscriptions/${subscriptionId}/cancel`,
    {
      method: "POST",
      headers: {
        Authorization: basicAuthHeader(config),
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ cancel_at_cycle_end: 0 }),
    },
  );

  if (!response.ok) {
    const body = (await response.json()) as { error?: { description?: string } };
    throw new Error(
      body.error?.description ?? "Failed to cancel Razorpay subscription",
    );
  }
}

export function verifyRazorpayPaymentSignature(
  config: RazorpayConfig,
  input: {
    razorpayOrderId: string;
    razorpayPaymentId: string;
    razorpaySignature: string;
  },
): boolean {
  return verifyRazorpayHmac(
    config,
    `${input.razorpayOrderId}|${input.razorpayPaymentId}`,
    input.razorpaySignature,
  );
}

export function verifyRazorpaySubscriptionSignature(
  config: RazorpayConfig,
  input: {
    razorpaySubscriptionId: string;
    razorpayPaymentId: string;
    razorpaySignature: string;
  },
): boolean {
  return verifyRazorpayHmac(
    config,
    `${input.razorpayPaymentId}|${input.razorpaySubscriptionId}`,
    input.razorpaySignature,
  );
}

function verifyRazorpayHmac(
  config: RazorpayConfig,
  payload: string,
  signature: string,
): boolean {
  if (!config.keySecret || !signature) {
    return false;
  }

  const expected = createHmac("sha256", config.keySecret)
    .update(payload)
    .digest("hex");

  return safeEqual(expected, signature);
}

export type RazorpayRemotePayment = {
  id: string;
  orderId: string;
  status: string;
  amountMinor?: number;
};

export function razorpayRemotePaymentConfirmsOrder(
  payment: RazorpayRemotePayment,
  providerOrderId: string,
): boolean {
  const status = payment.status.toLowerCase();
  return (
    payment.orderId === providerOrderId &&
    (status === "captured" || status === "authorized")
  );
}

export type RazorpayRemoteSubscription = {
  id: string;
  status: string;
};

export function razorpaySubscriptionConfirmsActivation(
  subscription: RazorpayRemoteSubscription,
): boolean {
  const status = subscription.status.toLowerCase();
  return status === "authenticated" || status === "active";
}

export async function fetchRazorpaySubscription(
  config: RazorpayConfig,
  subscriptionId: string,
  fetchImpl: typeof fetch = fetch,
): Promise<RazorpayRemoteSubscription | null> {
  if (!subscriptionId.trim()) {
    return null;
  }
  try {
    const response = await fetchImpl(
      `https://api.razorpay.com/v1/subscriptions/${subscriptionId}`,
      {
        headers: { Authorization: basicAuthHeader(config) },
        signal: AbortSignal.timeout(8000),
      },
    );
    const body = (await response.json()) as {
      id?: string;
      status?: string;
    };
    if (!response.ok || !body.id) {
      return null;
    }
    return {
      id: body.id,
      status: body.status ?? "",
    };
  } catch {
    return null;
  }
}

export async function fetchRazorpayPayment(
  config: RazorpayConfig,
  paymentId: string,
  fetchImpl: typeof fetch = fetch,
): Promise<RazorpayRemotePayment | null> {
  if (!paymentId.trim()) {
    return null;
  }
  try {
    const response = await fetchImpl(
      `https://api.razorpay.com/v1/payments/${paymentId}`,
      {
        headers: { Authorization: basicAuthHeader(config) },
        signal: AbortSignal.timeout(8000),
      },
    );
    const body = (await response.json()) as {
      id?: string;
      order_id?: string;
      status?: string;
      amount?: number;
    };
    if (!response.ok || !body.id || !body.order_id) {
      return null;
    }
    return {
      id: body.id,
      orderId: body.order_id,
      status: body.status ?? "",
      amountMinor:
        typeof body.amount === "number" && Number.isFinite(body.amount)
          ? body.amount
          : undefined,
    };
  } catch {
    return null;
  }
}

export async function fetchRazorpayCapturedPaymentForOrder(
  config: RazorpayConfig,
  orderId: string,
  fetchImpl: typeof fetch = fetch,
): Promise<RazorpayRemotePayment | null> {
  if (!orderId.trim()) {
    return null;
  }
  try {
    const response = await fetchImpl(
      `https://api.razorpay.com/v1/orders/${orderId}/payments`,
      {
        headers: { Authorization: basicAuthHeader(config) },
        signal: AbortSignal.timeout(8000),
      },
    );
    const body = (await response.json()) as {
      items?: Array<{
        id?: string;
        order_id?: string;
        status?: string;
        amount?: number;
      }>;
    };
    if (!response.ok || !Array.isArray(body.items)) {
      return null;
    }
    for (const item of body.items) {
      if (!item.id || !item.order_id) {
        continue;
      }
      const payment: RazorpayRemotePayment = {
        id: item.id,
        orderId: item.order_id,
        status: item.status ?? "",
        amountMinor:
          typeof item.amount === "number" && Number.isFinite(item.amount)
            ? item.amount
            : undefined,
      };
      if (razorpayRemotePaymentConfirmsOrder(payment, orderId)) {
        return payment;
      }
    }
    return null;
  } catch {
    return null;
  }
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
