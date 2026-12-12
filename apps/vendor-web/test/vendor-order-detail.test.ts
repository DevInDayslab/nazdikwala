import { describe, expect, test } from "bun:test";

import {
  canAssignPlatformDelivery,
  canMarkDispatch,
  canMarkReady,
  dispatchTargetStatus,
  markReadyTargetStatus,
  stepForOrderStatus,
  stepVisualState,
  isOrderDetailExitError,
  timelineCurrentStep,
  type OrderFulfillmentContext,
} from "../src/lib/vendor-order-detail";

function pickupCtx(
  overrides: Partial<OrderFulfillmentContext> = {},
): OrderFulfillmentContext {
  return {
    orderStatus: "CONFIRMED",
    fulfillmentType: "SELF_PICKUP",
    paymentMode: "RAZORPAY",
    paymentStatus: "CAPTURED",
    needsPreparation: true,
    currentStep: stepForOrderStatus(overrides.orderStatus ?? "CONFIRMED"),
    ...overrides,
  };
}

describe("vendor order detail fulfillment", () => {
  test("detects acceptance window errors for list redirect", () => {
    expect(isOrderDetailExitError("Order acceptance window has expired")).toBe(true);
    expect(isOrderDetailExitError("Session expired. Please sign in again.")).toBe(false);
  });

  test("pending acceptance shows no completed progress steps", () => {
    expect(timelineCurrentStep("PENDING_VENDOR_ACCEPTANCE")).toBeNull();
    expect(stepVisualState("accepted", null)).toBe("upcoming");
    const pending = pickupCtx({ orderStatus: "PENDING_VENDOR_ACCEPTANCE" });
    expect(canMarkReady(pending)).toBe(false);
  });

  test("self-pickup skips platform delivery assignment", () => {
    expect(
      canAssignPlatformDelivery({
        orderStatus: "CONFIRMED",
        fulfillmentType: "SELF_PICKUP",
        platformDeliveryStatus: null,
      }),
    ).toBe(false);
  });

  test("self-pickup advances CONFIRMED → PACKING → DELIVERED", () => {
    const confirmed = pickupCtx();
    expect(canMarkReady(confirmed)).toBe(true);
    expect(markReadyTargetStatus(confirmed)).toBe("PACKING");
    expect(canMarkDispatch(confirmed)).toBe(false);

    const packing = pickupCtx({
      orderStatus: "PACKING",
      currentStep: "preparing",
    });
    expect(canMarkDispatch(packing)).toBe(true);
    expect(dispatchTargetStatus(packing)).toBe("DELIVERED");
  });
});
