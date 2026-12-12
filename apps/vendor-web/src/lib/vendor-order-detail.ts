/** Mirrors vendor-app `OrderDetails` fulfillment helpers. */

export type FulfillmentStep = "accepted" | "preparing" | "out_for_delivery" | "delivered";

const TERMINAL_STATUSES = new Set(["EXPIRED", "CANCELLED", "REJECTED"]);

export function vendorFulfillmentLabel(fulfillmentType: string): string {
  switch (fulfillmentType) {
    case "SELF_PICKUP":
      return "Self-pickup";
    case "PARTNER_DELIVERY":
      return "Gloxal delivery";
    default:
      return "Merchant delivery";
  }
}

export function paymentModeLabel(mode: string): string {
  switch (mode) {
    case "DIRECT_UPI":
      return "UPI";
    case "RAZORPAY":
      return "Razorpay";
    case "COD":
      return "Cash on delivery";
    default:
      return mode || "—";
  }
}

export function paymentStatusLabel(status: string): string {
  switch (status) {
    case "CUSTOMER_MARKED_PAID":
      return "Customer marked paid";
    case "VENDOR_PAYMENT_CONFIRMED":
    case "VENDOR_CONFIRMED":
      return "Payment confirmed";
    case "PENDING":
      return "Pending";
    case "DISPUTED":
      return "Disputed";
    case "CAPTURED":
      return "Captured";
    default:
      return status
        .split("_")
        .filter(Boolean)
        .map((part) => part.charAt(0) + part.slice(1).toLowerCase())
        .join(" ");
  }
}

export function isOrderAwaitingVendorAcceptance(orderStatus: string): boolean {
  return orderStatus === "PENDING_VENDOR_ACCEPTANCE";
}

/** Errors where the vendor should leave detail and return to the order list. */
export function isOrderDetailExitError(message: string): boolean {
  const m = message.toLowerCase();
  if (m.includes("session expired") || m.includes("sign in")) return false;
  return (
    m.includes("acceptance window") ||
    m.includes("order not found") ||
    (m.includes("order") && m.includes("expired"))
  );
}

export function stepForOrderStatus(orderStatus: string): FulfillmentStep {
  switch (orderStatus) {
    case "CONFIRMED":
      return "accepted";
    case "PACKING":
      return "preparing";
    case "OUT_FOR_DELIVERY":
      return "out_for_delivery";
    case "DELIVERED":
    case "COMPLETED":
      return "delivered";
    case "PENDING_VENDOR_ACCEPTANCE":
      return "accepted";
    default:
      return "accepted";
  }
}

/** Progress stepper only — nothing is completed until the vendor accepts. */
export function timelineCurrentStep(orderStatus: string): FulfillmentStep | null {
  if (isOrderAwaitingVendorAcceptance(orderStatus)) return null;
  return stepForOrderStatus(orderStatus);
}

export function isTerminalOrderStatus(orderStatus: string): boolean {
  return TERMINAL_STATUSES.has(orderStatus);
}

export function statusTimelineHeadline(orderStatus: string): string {
  switch (orderStatus) {
    case "EXPIRED":
      return "Not accepted";
    case "CANCELLED":
      return "Cancelled";
    case "REJECTED":
      return "Rejected";
    case "PENDING_VENDOR_ACCEPTANCE":
      return "Awaiting acceptance";
    default:
      return "Accepted";
  }
}

export type OrderFulfillmentContext = {
  orderStatus: string;
  fulfillmentType: string;
  paymentMode: string;
  paymentStatus: string;
  needsPreparation: boolean;
  currentStep: FulfillmentStep;
};

function isPickup(fulfillmentType: string): boolean {
  return fulfillmentType === "SELF_PICKUP";
}

function isPaymentConfirmed(paymentStatus: string): boolean {
  return paymentStatus === "VENDOR_PAYMENT_CONFIRMED" || paymentStatus === "VENDOR_CONFIRMED";
}

export function isPaymentBlockingFulfillment(ctx: OrderFulfillmentContext): boolean {
  if (isOrderAwaitingVendorAcceptance(ctx.orderStatus)) return false;
  if (ctx.paymentMode !== "DIRECT_UPI") return false;
  return !isPaymentConfirmed(ctx.paymentStatus);
}

export function canMarkReady(ctx: OrderFulfillmentContext): boolean {
  if (
    isOrderAwaitingVendorAcceptance(ctx.orderStatus) ||
    isTerminalOrderStatus(ctx.orderStatus) ||
    isPaymentBlockingFulfillment(ctx)
  ) {
    return false;
  }
  if (isPickup(ctx.fulfillmentType)) {
    return ctx.currentStep === "accepted";
  }
  if (!ctx.needsPreparation) return false;
  return ctx.currentStep === "accepted" || ctx.currentStep === "preparing";
}

export function markReadyActionLabel(ctx: OrderFulfillmentContext): string {
  if (ctx.currentStep === "accepted") {
    return ctx.needsPreparation ? "Start preparing" : "Ready for pickup";
  }
  if (ctx.currentStep === "preparing" && !isPickup(ctx.fulfillmentType)) {
    return "Ready for dispatch";
  }
  return ctx.needsPreparation ? "Start preparing" : "Ready for pickup";
}

export function markReadyTargetStatus(ctx: OrderFulfillmentContext): string | null {
  if (ctx.currentStep === "accepted") return "PACKING";
  if (ctx.currentStep === "preparing" && !isPickup(ctx.fulfillmentType)) {
    return "OUT_FOR_DELIVERY";
  }
  return null;
}

export function canMarkDispatch(ctx: OrderFulfillmentContext): boolean {
  if (
    isOrderAwaitingVendorAcceptance(ctx.orderStatus) ||
    isTerminalOrderStatus(ctx.orderStatus) ||
    isPaymentBlockingFulfillment(ctx)
  ) {
    return false;
  }
  if (isPickup(ctx.fulfillmentType)) {
    return ctx.currentStep === "preparing";
  }
  if (!ctx.needsPreparation && ctx.currentStep === "accepted") {
    return true;
  }
  return ctx.currentStep === "out_for_delivery";
}

export function dispatchActionLabel(ctx: OrderFulfillmentContext): string {
  if (isPickup(ctx.fulfillmentType)) return "Mark collected";
  return "Mark out for delivery";
}

export function dispatchTargetStatus(ctx: OrderFulfillmentContext): string {
  if (isPickup(ctx.fulfillmentType)) return "DELIVERED";
  if (!ctx.needsPreparation && ctx.currentStep === "accepted") {
    return "OUT_FOR_DELIVERY";
  }
  return "DELIVERED";
}

export function preparingStepLabel(ctx: OrderFulfillmentContext): string {
  return ctx.needsPreparation ? "Preparing order" : "Ready for pickup";
}

export function deliveredStepLabel(ctx: OrderFulfillmentContext): string {
  return isPickup(ctx.fulfillmentType) ? "Collected" : "Delivered";
}

export function showPreparingStep(ctx: OrderFulfillmentContext): boolean {
  return ctx.needsPreparation || isPickup(ctx.fulfillmentType);
}

export function showOutForDeliveryStep(ctx: OrderFulfillmentContext): boolean {
  return !isPickup(ctx.fulfillmentType);
}

export function canAssignPlatformDelivery(input: {
  orderStatus: string;
  fulfillmentType: string;
  platformDeliveryStatus: string | null;
}): boolean {
  if (isTerminalOrderStatus(input.orderStatus) || input.fulfillmentType !== "PARTNER_DELIVERY") {
    return false;
  }
  const ready = input.orderStatus === "CONFIRMED" || input.orderStatus === "PACKING";
  const open = new Set([
    "",
    "PENDING_ASSIGNMENT",
    "FAILED",
    "REJECTED",
    "CANCELLED",
  ]);
  return ready && open.has(input.platformDeliveryStatus ?? "");
}

export function stepVisualState(
  step: FulfillmentStep,
  current: FulfillmentStep | null,
): "completed" | "active" | "upcoming" {
  if (current === null) return "upcoming";
  const order: FulfillmentStep[] = [
    "accepted",
    "preparing",
    "out_for_delivery",
    "delivered",
  ];
  const stepIndex = order.indexOf(step);
  const currentIndex = order.indexOf(current);
  if (stepIndex < currentIndex) return "completed";
  if (stepIndex === currentIndex) {
    return step === "delivered" ? "completed" : "active";
  }
  return "upcoming";
}

export function pendingRefundIdFromOrder(order: Record<string, unknown>): string | null {
  const refunds = order.refunds;
  if (!Array.isArray(refunds)) return null;
  for (const entry of refunds) {
    if (entry && typeof entry === "object" && !Array.isArray(entry)) {
      const row = entry as Record<string, unknown>;
      if (row.status === "PENDING" && typeof row.id === "string") return row.id;
    }
  }
  return null;
}

export function digitsPhoneE164(phone: string): string {
  const digits = phone.replace(/\D/g, "");
  if (digits.length === 10) return `+91${digits}`;
  if (digits.startsWith("91") && digits.length === 12) return `+${digits}`;
  return phone.startsWith("+") ? phone : `+${digits}`;
}

export function customerInitials(name: string): string {
  const parts = name.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return "NA";
  if (parts.length === 1) {
    const word = parts[0]!;
    return word.slice(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }
  return `${parts[0]![0] ?? ""}${parts[1]![0] ?? ""}`.toUpperCase();
}
