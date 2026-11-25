import { describe, expect, test } from "bun:test";

import {
  resolveVendorOrderActions,
  vendorFulfillmentBlockedReason,
  type VendorOrderActionsInput,
} from "../src/domain/vendor-order-actions.js";

function input(
  overrides: Partial<VendorOrderActionsInput> = {},
): VendorOrderActionsInput {
  return {
    orderStatus: "CONFIRMED",
    fulfillmentType: "VENDOR_DELIVERY",
    paymentMode: "COD",
    paymentStatus: "PENDING",
    needsPreparation: true,
    expiresAt: null,
    platformDeliveryStatus: null,
    hasRider: false,
    hasPendingDirectRefund: false,
    ...overrides,
  };
}

const names = (value: VendorOrderActionsInput, now?: Date) =>
  resolveVendorOrderActions(value, now).map((action) =>
    action.to_status ? `${action.action}:${action.to_status}` : action.action,
  );

describe("resolveVendorOrderActions", () => {
  test("a new request can be accepted or rejected until it expires", () => {
    const pending = input({
      orderStatus: "PENDING_VENDOR_ACCEPTANCE",
      expiresAt: new Date("2026-01-01T10:05:00Z"),
    });
    expect(names(pending, new Date("2026-01-01T10:00:00Z"))).toEqual([
      "accept",
      "reject",
    ]);
    expect(names(pending, new Date("2026-01-01T10:06:00Z"))).toEqual([]);
  });

  test("cash orders move step by step and allow a rider", () => {
    expect(names(input())).toEqual(["set_status:PACKING", "assign_rider"]);
    expect(names(input({ orderStatus: "PACKING" }))).toEqual([
      "set_status:OUT_FOR_DELIVERY",
      "assign_rider",
    ]);
    expect(names(input({ orderStatus: "OUT_FOR_DELIVERY" }))).toEqual([
      "set_status:DELIVERED",
      "assign_rider",
    ]);
  });

  test("delivery without preparation goes straight to dispatch", () => {
    expect(names(input({ needsPreparation: false }))).toEqual([
      "set_status:OUT_FOR_DELIVERY",
      "assign_rider",
    ]);
  });

  test("self pickup has no rider and ends as collected", () => {
    const pickup = input({
      fulfillmentType: "SELF_PICKUP",
      orderStatus: "PACKING",
    });
    expect(resolveVendorOrderActions(pickup)).toEqual([
      { action: "set_status", to_status: "DELIVERED", label: "Mark collected" },
    ]);
  });

  test("unpaid UPI orders cannot start fulfilment", () => {
    const unpaid = input({ paymentMode: "DIRECT_UPI" });
    expect(names(unpaid)).toEqual(["assign_rider"]);
    expect(vendorFulfillmentBlockedReason(unpaid)).toBe(
      "Waiting for the customer to pay.",
    );
  });

  test("a claimed payment can be confirmed or denied", () => {
    expect(
      names(
        input({
          paymentMode: "DIRECT_UPI",
          paymentStatus: "CUSTOMER_MARKED_PAID",
        }),
      ),
    ).toEqual(["confirm_payment", "deny_payment", "assign_rider"]);
  });

  test("a disputed order only offers payment confirmation", () => {
    expect(
      names(
        input({
          orderStatus: "DISPUTED",
          paymentMode: "DIRECT_UPI",
          paymentStatus: "DISPUTED",
        }),
      ),
    ).toEqual(["confirm_payment"]);
  });

  test("a confirmed UPI payment unblocks fulfilment", () => {
    expect(
      names(
        input({
          paymentMode: "DIRECT_UPI",
          paymentStatus: "VENDOR_PAYMENT_CONFIRMED",
        }),
      ),
    ).toEqual(["set_status:PACKING", "assign_rider"]);
  });

  test("platform delivery offers partner assignment while open", () => {
    const platform = input({ fulfillmentType: "PARTNER_DELIVERY" });
    expect(names(platform)).toContain("assign_delivery_partner");
    expect(
      names({ ...platform, platformDeliveryStatus: "ASSIGNED" }),
    ).not.toContain("assign_delivery_partner");
  });

  test("finished orders only keep a pending refund action", () => {
    expect(names(input({ orderStatus: "CANCELLED" }))).toEqual([]);
    expect(
      names(input({ orderStatus: "REJECTED", hasPendingDirectRefund: true })),
    ).toEqual(["confirm_refund"]);
  });
});
