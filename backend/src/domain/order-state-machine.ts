type OrderStatus =
  | "INITIATED"
  | "PENDING_VENDOR_ACCEPTANCE"
  | "CONFIRMED"
  | "PACKING"
  | "OUT_FOR_DELIVERY"
  | "DELIVERED"
  | "CANCELLED"
  | "REJECTED"
  | "EXPIRED"
  | "DISPUTED"
  | "COMPLETED";

export type FulfillmentType =
  | "SELF_PICKUP"
  | "VENDOR_DELIVERY"
  | "PARTNER_DELIVERY";

const PREPARATION_CATEGORY_SLUGS = new Set([
  "restaurant-food",
  "cafe-beverages",
  "bakery-sweets",
]);

const VENDOR_TRANSITIONS: Partial<Record<OrderStatus, OrderStatus[]>> = {
  PENDING_VENDOR_ACCEPTANCE: ["CONFIRMED", "REJECTED", "EXPIRED", "CANCELLED"],
  CONFIRMED: ["PACKING", "CANCELLED"],
  PACKING: ["OUT_FOR_DELIVERY", "DELIVERED", "CANCELLED"],
  OUT_FOR_DELIVERY: ["DELIVERED", "CANCELLED"],
  DELIVERED: ["COMPLETED"],
};

const CUSTOMER_CANCEL_FROM: OrderStatus[] = [
  "PENDING_VENDOR_ACCEPTANCE",
  "CONFIRMED",
];

export function vendorNeedsPreparation(categorySlug?: string | null): boolean {
  if (!categorySlug) return true;
  return PREPARATION_CATEGORY_SLUGS.has(categorySlug);
}

export function orderNeedsPreparationFromLines(
  items: { requiresPreparation: boolean }[],
  fallback = true,
): boolean {
  if (items.length === 0) return fallback;
  return items.some((item) => item.requiresPreparation);
}

export function canVendorTransition(
  from: OrderStatus,
  to: OrderStatus,
  context?: {
    fulfillmentType?: FulfillmentType;
    needsPreparation?: boolean;
  },
): boolean {
  if (to === "OUT_FOR_DELIVERY" && context?.fulfillmentType === "SELF_PICKUP") {
    return false;
  }
  if (
    from === "CONFIRMED" &&
    to === "OUT_FOR_DELIVERY" &&
    context?.needsPreparation === false &&
    context.fulfillmentType !== "SELF_PICKUP"
  ) {
    return true;
  }
  return VENDOR_TRANSITIONS[from]?.includes(to) ?? false;
}

export function canCustomerCancel(from: OrderStatus): boolean {
  return CUSTOMER_CANCEL_FROM.includes(from);
}

export function isTerminalStatus(status: OrderStatus): boolean {
  return ["COMPLETED", "CANCELLED", "REJECTED", "EXPIRED"].includes(status);
}

/** BB inbound status events must not regress NW orders at or past fulfilment end. */
export function isBbInboundImmutableOrderStatus(status: OrderStatus): boolean {
  return isTerminalStatus(status) || status === "DELIVERED";
}

/** Fulfillment is done; COMPLETED is the terminal success state. */
export function autoCompleteAfter(status: OrderStatus): "COMPLETED" | null {
  return status === "DELIVERED" ? "COMPLETED" : null;
}

export const VENDOR_PENDING_STATUSES = ["PENDING_VENDOR_ACCEPTANCE"] as const;

export const VENDOR_ACTIVE_STATUSES = [
  "CONFIRMED",
  "PACKING",
  "OUT_FOR_DELIVERY",
  "DISPUTED",
] as const;

export const VENDOR_COMPLETED_STATUSES = [
  "DELIVERED",
  "COMPLETED",
  "CANCELLED",
  "REJECTED",
  "EXPIRED",
] as const;

export function requiresPaymentBeforeFulfillment(
  paymentMode: string,
): boolean {
  return paymentMode === "DIRECT_UPI" || paymentMode === "RAZORPAY";
}

export function canStartFulfillment(input: {
  orderStatus: OrderStatus;
  paymentMode: string;
  paymentStatus: string;
}): boolean {
  if (input.orderStatus !== "CONFIRMED") {
    return false;
  }
  if (input.paymentMode === "COD") {
    return true;
  }
  if (input.paymentMode === "DIRECT_UPI") {
    return (
      input.paymentStatus === "VENDOR_PAYMENT_CONFIRMED" ||
      input.paymentStatus === "VENDOR_CONFIRMED"
    );
  }
  if (input.paymentMode === "RAZORPAY") {
    return input.paymentStatus === "CAPTURED";
  }
  return false;
}

export function isVendorPaymentConfirmed(paymentStatus: string): boolean {
  return (
    paymentStatus === "VENDOR_PAYMENT_CONFIRMED" ||
    paymentStatus === "VENDOR_CONFIRMED"
  );
}

export function isCustomerMarkedPaid(paymentStatus: string): boolean {
  return paymentStatus === "CUSTOMER_MARKED_PAID";
}

/** Minutes the vendor has to confirm after customer marks paid before dispute. */
export const DIRECT_UPI_VENDOR_CONFIRM_WINDOW_MS = 15 * 60 * 1000;

/** Minutes to resolve a disputed direct-UPI payment before auto-cancel. */
export const DIRECT_UPI_DISPUTE_RESOLUTION_WINDOW_MS = 15 * 60 * 1000;

/** Nudge customer to pay after the shop accepts (direct UPI / Razorpay). */
export const UNPAID_PAYMENT_REMINDER_MS = 12 * 60 * 1000;

/** Auto-cancel accepted orders when payment is still pending after this window. */
export const UNPAID_PAYMENT_DEADLINE_MS = 30 * 60 * 1000;

export function nextFulfillmentStatuses(
  fulfillmentType: FulfillmentType,
  needsPreparation = true,
): OrderStatus[] {
  if (fulfillmentType === "SELF_PICKUP") {
    return ["PACKING", "DELIVERED", "COMPLETED"];
  }
  if (!needsPreparation) {
    return ["OUT_FOR_DELIVERY", "DELIVERED", "COMPLETED"];
  }
  return ["PACKING", "OUT_FOR_DELIVERY", "DELIVERED", "COMPLETED"];
}
