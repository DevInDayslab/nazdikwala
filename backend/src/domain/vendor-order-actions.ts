import {
  canStartFulfillment,
  canVendorTransition,
  isCustomerMarkedPaid,
  isVendorPaymentConfirmed,
  type FulfillmentType,
} from "./order-state-machine.js";

type OrderStatus = Parameters<typeof canVendorTransition>[0];

export type VendorFulfillmentTarget =
  | "PACKING"
  | "OUT_FOR_DELIVERY"
  | "DELIVERED";

export type VendorOrderActionType =
  | "accept"
  | "reject"
  | "set_status"
  | "assign_delivery_partner"
  | "assign_rider"
  | "confirm_payment"
  | "deny_payment"
  | "confirm_refund";

export type VendorOrderAction = {
  action: VendorOrderActionType;
  label: string;
  to_status?: VendorFulfillmentTarget;
};

export type VendorOrderActionsInput = {
  orderStatus: OrderStatus;
  fulfillmentType: FulfillmentType;
  paymentMode: string;
  paymentStatus: string;
  needsPreparation: boolean;
  expiresAt: Date | null;
  platformDeliveryStatus: string | null;
  hasRider: boolean;
  hasPendingDirectRefund: boolean;
};

const OPEN_PLATFORM_DELIVERY = new Set([
  "",
  "PENDING_ASSIGNMENT",
  "FAILED",
  "REJECTED",
  "CANCELLED",
]);

function nextFulfillmentTarget(
  input: VendorOrderActionsInput,
): VendorFulfillmentTarget | null {
  const pickup = input.fulfillmentType === "SELF_PICKUP";
  switch (input.orderStatus) {
    case "CONFIRMED":
      return pickup || input.needsPreparation ? "PACKING" : "OUT_FOR_DELIVERY";
    case "PACKING":
      return pickup ? "DELIVERED" : "OUT_FOR_DELIVERY";
    case "OUT_FOR_DELIVERY":
      return "DELIVERED";
    default:
      return null;
  }
}

function fulfillmentLabel(
  input: VendorOrderActionsInput,
  target: VendorFulfillmentTarget,
): string {
  switch (target) {
    case "PACKING":
      return input.needsPreparation ? "Start preparing" : "Ready for pickup";
    case "OUT_FOR_DELIVERY":
      return input.orderStatus === "PACKING"
        ? "Ready for dispatch"
        : "Mark out for delivery";
    case "DELIVERED":
      return input.fulfillmentType === "SELF_PICKUP"
        ? "Mark collected"
        : "Mark delivered";
  }
}

/** Why the next fulfilment step is unavailable, or null when it is not blocked. */
export function vendorFulfillmentBlockedReason(
  input: VendorOrderActionsInput,
): string | null {
  if (input.orderStatus === "DISPUTED") {
    return "Payment is disputed. Confirm the payment to continue this order.";
  }
  if (input.orderStatus !== "CONFIRMED" || canStartFulfillment(input)) {
    return null;
  }
  return isCustomerMarkedPaid(input.paymentStatus)
    ? "Confirm the payment before fulfilling this order."
    : "Waiting for the customer to pay.";
}

/**
 * What the shop may do with an order right now. Partner clients render these
 * as buttons, so the rules live here instead of being repeated in each app.
 */
export function resolveVendorOrderActions(
  input: VendorOrderActionsInput,
  now = new Date(),
): VendorOrderAction[] {
  const actions: VendorOrderAction[] = [];
  const status = input.orderStatus;

  if (status === "PENDING_VENDOR_ACCEPTANCE") {
    const expired = input.expiresAt !== null && input.expiresAt <= now;
    if (!expired) {
      actions.push(
        { action: "accept", label: "Accept order" },
        { action: "reject", label: "Reject order" },
      );
    }
  }

  if (
    input.paymentMode === "DIRECT_UPI" &&
    (status === "CONFIRMED" || status === "DISPUTED") &&
    !isVendorPaymentConfirmed(input.paymentStatus)
  ) {
    const claimed = isCustomerMarkedPaid(input.paymentStatus);
    if (claimed || status === "DISPUTED") {
      actions.push({ action: "confirm_payment", label: "Payment received" });
    }
    if (claimed) {
      actions.push({ action: "deny_payment", label: "Payment not received" });
    }
  }

  const target = nextFulfillmentTarget(input);
  if (
    target &&
    vendorFulfillmentBlockedReason(input) === null &&
    canVendorTransition(status, target, {
      fulfillmentType: input.fulfillmentType,
      needsPreparation: input.needsPreparation,
    })
  ) {
    actions.push({
      action: "set_status",
      to_status: target,
      label: fulfillmentLabel(input, target),
    });
  }

  if (
    input.fulfillmentType === "PARTNER_DELIVERY" &&
    (status === "CONFIRMED" || status === "PACKING") &&
    OPEN_PLATFORM_DELIVERY.has(input.platformDeliveryStatus ?? "")
  ) {
    actions.push({
      action: "assign_delivery_partner",
      label: "Assign delivery partner",
    });
  }

  if (
    input.fulfillmentType === "VENDOR_DELIVERY" &&
    (status === "CONFIRMED" ||
      status === "PACKING" ||
      status === "OUT_FOR_DELIVERY")
  ) {
    actions.push({
      action: "assign_rider",
      label: input.hasRider ? "Change rider" : "Assign rider",
    });
  }

  if (input.hasPendingDirectRefund) {
    actions.push({ action: "confirm_refund", label: "Confirm refund sent" });
  }

  return actions;
}
