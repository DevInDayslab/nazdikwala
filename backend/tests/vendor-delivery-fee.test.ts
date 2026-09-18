import { describe, expect, it } from "bun:test";

import {
  createVendorBodySchema,
  orderAcceptBodySchema,
  updateVendorBodySchema,
} from "../src/validators/index.js";
import {
  deliveryFulfillmentSubtitle,
  serializeShopCustomerDistance,
} from "../src/utils/serializers.js";

const baseCreate = {
  name: "Fee Shop",
  latitude: 23.2599,
  longitude: 77.4126,
};

describe("vendor delivery fee cap", () => {
  it("accepts 0 and the max, rejects above the cap", () => {
    expect(
      createVendorBodySchema.safeParse({ ...baseCreate, deliveryFee: 0 }).success,
    ).toBe(true);
    expect(
      createVendorBodySchema.safeParse({ ...baseCreate, deliveryFee: 500 })
        .success,
    ).toBe(true);
    expect(
      createVendorBodySchema.safeParse({ ...baseCreate, deliveryFee: 501 })
        .success,
    ).toBe(false);
    expect(updateVendorBodySchema.safeParse({ deliveryFee: 0 }).success).toBe(
      true,
    );
    expect(updateVendorBodySchema.safeParse({ deliveryFee: 501 }).success).toBe(
      false,
    );
  });

  it("accepts an optional per-order deliveryFeeMinor within the rupee cap", () => {
    expect(orderAcceptBodySchema.safeParse(undefined).success).toBe(true);
    expect(orderAcceptBodySchema.safeParse({}).success).toBe(true);
    expect(
      orderAcceptBodySchema.safeParse({ deliveryFeeMinor: 0 }).success,
    ).toBe(true);
    expect(
      orderAcceptBodySchema.safeParse({ deliveryFeeMinor: 50000 }).success,
    ).toBe(true);
    expect(
      orderAcceptBodySchema.safeParse({ deliveryFeeMinor: 50001 }).success,
    ).toBe(false);
  });
});

describe("delivery fulfillment subtitle", () => {
  it("shows free copy only when the vendor fee is zero", () => {
    expect(deliveryFulfillmentSubtitle(0)).toBe("No delivery charges");
  });

  it("does not quote an amount when the vendor charges for delivery", () => {
    expect(deliveryFulfillmentSubtitle(70)).toBe(
      "Delivery charges will be applied according to the distance",
    );
    expect(deliveryFulfillmentSubtitle(70)).not.toContain("₹");
  });
});

describe("shop-to-customer delivery distance", () => {
  it("formats haversine distance between shop and address", () => {
    const result = serializeShopCustomerDistance(
      { latitude: 23.2599, longitude: 77.4126 },
      { latitude: "23.2689", longitude: "77.4126" },
    );
    expect(result).not.toBeNull();
    expect(result!.distanceMeters).toBeGreaterThan(900);
    expect(result!.distanceMeters).toBeLessThan(1100);
    expect(result!.distance).toBe("1.0 km");
  });

  it("returns null when the address has no coordinates", () => {
    expect(
      serializeShopCustomerDistance(
        { latitude: 23.2599, longitude: 77.4126 },
        { latitude: null, longitude: null },
      ),
    ).toBeNull();
  });
});
