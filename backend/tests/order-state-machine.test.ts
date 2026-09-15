import { describe, expect, it } from "bun:test";

import {
  autoCompleteAfter,
  canCustomerCancel,
  VENDOR_ACTIVE_STATUSES,
  VENDOR_COMPLETED_STATUSES,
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
