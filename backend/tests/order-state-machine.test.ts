import { describe, expect, it } from "bun:test";

import { canCustomerCancel } from "../src/domain/order-state-machine.ts";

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
