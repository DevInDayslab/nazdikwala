import { describe, expect, it } from "bun:test";

import {
  autoCompleteAfter,
  canCustomerCancel,
  canVendorTransition,
  orderNeedsPreparationFromLines,
  VENDOR_ACTIVE_STATUSES,
  VENDOR_COMPLETED_STATUSES,
  vendorNeedsPreparation,
} from "../src/domain/order-state-machine.js";

describe("customer cancel", () => {
  it("allows cancel before packing", () => {
    expect(canCustomerCancel("PENDING_VENDOR_ACCEPTANCE")).toBe(true);
    expect(canCustomerCancel("CONFIRMED")).toBe(true);
  });

  it("blocks cancel after fulfillment starts", () => {
    expect(canCustomerCancel("PACKING")).toBe(false);
    expect(canCustomerCancel("OUT_FOR_DELIVERY")).toBe(false);
    expect(canCustomerCancel("DELIVERED")).toBe(false);
    expect(canCustomerCancel("CANCELLED")).toBe(false);
  });
});

describe("vendor order tabs", () => {
  it("keeps confirmed and in-flight orders in active", () => {
    expect(VENDOR_ACTIVE_STATUSES).toContain("CONFIRMED");
    expect(VENDOR_ACTIVE_STATUSES).toContain("DISPUTED");
    expect(VENDOR_COMPLETED_STATUSES).not.toContain("CONFIRMED");
  });

  it("puts delivered orders in completed, not active", () => {
    expect(VENDOR_ACTIVE_STATUSES).not.toContain("DELIVERED");
    expect(VENDOR_COMPLETED_STATUSES).toContain("DELIVERED");
    expect(VENDOR_COMPLETED_STATUSES).toContain("COMPLETED");
  });

  it("auto-completes after delivery", () => {
    expect(autoCompleteAfter("DELIVERED")).toBe("COMPLETED");
    expect(autoCompleteAfter("PACKING")).toBeNull();
    expect(autoCompleteAfter("OUT_FOR_DELIVERY")).toBeNull();
  });
});

describe("order preparation from lines", () => {
  it("needs preparation when any line requires it", () => {
    expect(
      orderNeedsPreparationFromLines([
        { requiresPreparation: false },
        { requiresPreparation: true },
      ]),
    ).toBe(true);
    expect(
      orderNeedsPreparationFromLines([
        { requiresPreparation: false },
        { requiresPreparation: false },
      ]),
    ).toBe(false);
    expect(orderNeedsPreparationFromLines([])).toBe(true);
  });
});

describe("fulfillment transitions", () => {
  it("lets retail delivery skip packing", () => {
    expect(
      canVendorTransition("CONFIRMED", "OUT_FOR_DELIVERY", {
        fulfillmentType: "VENDOR_DELIVERY",
        needsPreparation: false,
      }),
    ).toBe(true);
    expect(
      canVendorTransition("CONFIRMED", "OUT_FOR_DELIVERY", {
        fulfillmentType: "VENDOR_DELIVERY",
        needsPreparation: true,
      }),
    ).toBe(false);
  });

  it("blocks out for delivery on pickup", () => {
    expect(
      canVendorTransition("PACKING", "OUT_FOR_DELIVERY", {
        fulfillmentType: "SELF_PICKUP",
        needsPreparation: false,
      }),
    ).toBe(false);
    expect(
      canVendorTransition("PACKING", "DELIVERED", {
        fulfillmentType: "SELF_PICKUP",
        needsPreparation: false,
      }),
    ).toBe(true);
  });

  it("keeps food on packing first", () => {
    expect(
      canVendorTransition("CONFIRMED", "PACKING", {
        fulfillmentType: "VENDOR_DELIVERY",
        needsPreparation: true,
      }),
    ).toBe(true);
    expect(vendorNeedsPreparation("grocery-kirana")).toBe(false);
    expect(vendorNeedsPreparation("pharmacy-chemist")).toBe(false);
    expect(vendorNeedsPreparation("cafe-beverages")).toBe(true);
    expect(vendorNeedsPreparation("restaurant-food")).toBe(true);
  });
});
