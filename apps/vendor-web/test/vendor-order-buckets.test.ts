import { describe, expect, test } from "bun:test";

import {
  orderMatchesVendorListTab,
  vendorOrderListBucket,
} from "../src/lib/vendor-order-buckets";

describe("vendor order list buckets", () => {
  test("confirmed orders stay active (including awaiting UPI payment)", () => {
    expect(vendorOrderListBucket("CONFIRMED")).toBe("active");
    expect(orderMatchesVendorListTab("CONFIRMED", "active")).toBe(true);
    expect(orderMatchesVendorListTab("CONFIRMED", "completed")).toBe(false);
  });

  test("terminal orders land in completed", () => {
    expect(vendorOrderListBucket("DELIVERED")).toBe("completed");
    expect(vendorOrderListBucket("CANCELLED")).toBe("completed");
  });
});
