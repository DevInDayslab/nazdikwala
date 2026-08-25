import { describe, expect, it } from "bun:test";

import {
  canStartFulfillment,
  isCustomerMarkedPaid,
  isVendorPaymentConfirmed,
} from "../src/domain/order-state-machine.js";
import { paymentConfirmationBodySchema } from "../src/validators/index.js";
import { buildUpiPayDeepLink } from "../src/utils/upi.js";

describe("direct UPI helpers", () => {
  it("builds the standard UPI deep link", () => {
    const link = buildUpiPayDeepLink({
      vendorUpiId: "shop@upi",
      vendorName: "Punjabi Dhaba",
      amountMajor: "249.00",
      orderNumber: "NW-1001",
    });

    expect(link.startsWith("upi://pay?")).toBe(true);
    expect(link).toContain("pa=shop%40upi");
    expect(link).toContain("pn=Punjabi+Dhaba");
    expect(link).toContain("am=249.00");
    expect(link).toContain("tn=Order-NW-1001");
    expect(link).toContain("cu=INR");
  });

  it("requires vendor payment confirmation before fulfillment", () => {
    expect(
      canStartFulfillment({
        orderStatus: "CONFIRMED",
        paymentMode: "DIRECT_UPI",
        paymentStatus: "CUSTOMER_MARKED_PAID",
      }),
    ).toBe(false);

    expect(
      canStartFulfillment({
        orderStatus: "CONFIRMED",
        paymentMode: "DIRECT_UPI",
        paymentStatus: "VENDOR_PAYMENT_CONFIRMED",
      }),
    ).toBe(true);

    expect(isCustomerMarkedPaid("CUSTOMER_MARKED_PAID")).toBe(true);
    expect(isVendorPaymentConfirmed("VENDOR_CONFIRMED")).toBe(true);
  });

  it("accepts optional/null screenshotAssetId on customer confirmation", () => {
    expect(
      paymentConfirmationBodySchema.parse({ role: "customer" }).screenshotAssetId,
    ).toBeUndefined();
    expect(
      paymentConfirmationBodySchema.parse({
        role: "customer",
        screenshotAssetId: null,
      }).screenshotAssetId,
    ).toBeNull();
  });
});
