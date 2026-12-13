import { describe, expect, test } from "bun:test";

import {
  mapNwOrderStatusToBb,
  shouldEnqueueBillingBabaStockOnFulfillment,
} from "../src/utils/integration-order-status.js";

describe("shouldEnqueueBillingBabaStockOnFulfillment", () => {
  test("fulfilled statuses without invoice enqueue stock movement", () => {
    expect(shouldEnqueueBillingBabaStockOnFulfillment("DELIVERED", false)).toBe(
      true,
    );
    expect(shouldEnqueueBillingBabaStockOnFulfillment("COMPLETED", false)).toBe(
      true,
    );
  });

  test("skips when invoice already linked", () => {
    expect(shouldEnqueueBillingBabaStockOnFulfillment("DELIVERED", true)).toBe(
      false,
    );
  });

  test("in-progress statuses do not enqueue stock", () => {
    expect(shouldEnqueueBillingBabaStockOnFulfillment("PACKING", false)).toBe(
      false,
    );
    expect(mapNwOrderStatusToBb("DELIVERED", false)).toBe("accepted");
  });
});