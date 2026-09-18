import { describe, expect, it } from "bun:test";

import {
  publishVendorOrderEvent,
  vendorOpsHub,
} from "../src/realtime/vendor-ops-hub.js";

describe("vendor ops hub", () => {
  it("fan-outs order.created only to that vendor", () => {
    const mine: unknown[] = [];
    const other: unknown[] = [];
    const unsubMine = vendorOpsHub.subscribeVendor("vendor-1", (event) => {
      mine.push(event);
    });
    const unsubOther = vendorOpsHub.subscribeVendor("vendor-2", (event) => {
      other.push(event);
    });

    publishVendorOrderEvent("order.created", {
      id: "order-1",
      vendorId: "vendor-1",
      orderStatus: "PENDING_VENDOR_ACCEPTANCE",
      paymentStatus: "PENDING",
    });

    expect(mine).toEqual([
      {
        type: "order.created",
        vendorId: "vendor-1",
        orderId: "order-1",
        orderStatus: "PENDING_VENDOR_ACCEPTANCE",
        paymentStatus: "PENDING",
      },
    ]);
    expect(other).toEqual([]);

    unsubMine();
    unsubOther();
  });
});
