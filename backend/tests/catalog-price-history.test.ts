import { describe, expect, it } from "bun:test";

import { productPriceChanged } from "../src/repositories/catalog.repository.js";
import type { Repositories } from "../src/repositories/index.js";
import { ProductService } from "../src/services/profile.service.js";

const now = new Date("2026-03-01T00:00:00.000Z");

const product = {
  id: "11111111-1111-1111-1111-111111111111",
  vendorId: "22222222-2222-2222-2222-222222222222",
  categoryId: null,
  catalogSectionId: null,
  name: "Atta 5kg",
  description: null,
  subtitle: null,
  imageUrl: null,
  galleryUrls: [],
  price: "50.00",
  mrp: "60.00",
  quantityLabel: "5 kg",
  supportsPickup: true,
  supportsDelivery: true,
  deliveryFee: "0",
  isAvailable: true,
  isActive: true,
  isVeg: true,
  ratingAverage: "4.50",
  reviewCount: 12,
  returnPolicyLabel: null,
  information: null,
  masterProductId: "33333333-3333-3333-3333-333333333333",
  needsReview: false,
  createdAt: now,
  updatedAt: now,
};

const vendor = {
  id: product.vendorId,
  ownerUserId: null,
  name: "Test Kirana",
  description: null,
  phone: null,
  whatsappNumber: null,
  uniqueNazdikwalaId: "NWTEST1",
  categoryId: null,
  vendorKind: "SHOP" as const,
  verificationStatus: "VERIFIED" as const,
  operationalStatus: "OPEN" as const,
  isLateNight: false,
  ratingAverage: "4.50",
  ratingCount: 10,
  completedOrdersCount: 4,
  latitude: "23.2599000",
  longitude: "77.4126000",
  address: null,
  city: null,
  state: null,
  postalCode: null,
  locality: "MP Nagar",
  imageUrl: null,
  coverImageUrl: null,
  offerLabel: null,
  openTime: null,
  closeTime: null,
  supportsDelivery: true,
  supportsBooking: false,
  supportsFastDelivery: false,
  deliveryFee: "0",
  fastDeliverySurcharge: "0",
  about: null,
  isSponsored: false,
  fssaiLicenseNumber: null,
  customCategoryLabel: null,
  supportsAdvanceBooking: false,
  createdAt: now,
  updatedAt: now,
};

const history = [
  {
    id: "44444444-4444-4444-4444-444444444444",
    productId: product.id,
    price: "55.00",
    mrp: "60.00",
    effectiveFrom: new Date("2026-01-01T00:00:00.000Z"),
    effectiveTo: now,
    createdAt: now,
  },
  {
    id: "55555555-5555-5555-5555-555555555555",
    productId: product.id,
    price: "50.00",
    mrp: "60.00",
    effectiveFrom: now,
    effectiveTo: null,
    createdAt: now,
  },
];

function serviceWith(options: {
  isPremium?: boolean;
  nearby?: Array<{
    product: typeof product;
    vendor: typeof vendor;
  }>;
}) {
  let listedHistory = false;
  let listedNearby = false;
  const repos = {
    catalog: {
      findProductWithInventory: async () => ({ product, inventory: null }),
      listPriceHistory: async () => {
        listedHistory = true;
        return history;
      },
      listSectionsByVendor: async () => [],
      listNearbySameSku: async () => {
        listedNearby = true;
        return options.nearby ?? [];
      },
    },
    vendor: {
      findVerifiedById: async () => vendor,
    },
    user: {
      getById: async () =>
        options.isPremium == null
          ? null
          : { id: "user-1", isPremium: options.isPremium },
    },
    product: {
      listHighlights: async () => [],
    },
  } as unknown as Repositories;

  return {
    service: new ProductService(repos),
    listed: () => ({ listedHistory, listedNearby }),
  };
}

describe("productPriceChanged", () => {
  it("skips history writes when price and mrp are unchanged", () => {
    expect(
      productPriceChanged(
        { price: "50.00", mrp: "60.00" },
        { price: "50.00", mrp: "60.00" },
      ),
    ).toBe(false);
    expect(
      productPriceChanged({ price: "50.00", mrp: "60.00" }, {}),
    ).toBe(false);
  });

  it("writes history when price or mrp changes", () => {
    expect(
      productPriceChanged(
        { price: "50.00", mrp: "60.00" },
        { price: "45.00" },
      ),
    ).toBe(true);
    expect(
      productPriceChanged({ price: "50.00", mrp: "60.00" }, { mrp: "70.00" }),
    ).toBe(true);
  });
});

describe("ProductService.getProduct price history", () => {
  it("omits history and nearby sellers for anonymous and free users", async () => {
    const anonymous = serviceWith({});
    const free = serviceWith({ isPremium: false });

    const anonymousBody = await anonymous.service.getProduct(product.id);
    const freeBody = await free.service.getProduct(product.id, {
      userId: "user-1",
      lat: 23.25,
      lng: 77.41,
    });

    expect(anonymousBody.priceHistory).toEqual([]);
    expect(anonymousBody.nearbySellers).toEqual([]);
    expect(freeBody.priceHistory).toEqual([]);
    expect(freeBody.nearbySellers).toEqual([]);
    expect(anonymous.listed().listedHistory).toBe(false);
    expect(free.listed().listedHistory).toBe(false);
    expect(free.listed().listedNearby).toBe(false);
  });

  it("returns closed intervals and nearby same-SKU prices for Premium", async () => {
    const nearbyVendor = {
      ...vendor,
      id: "66666666-6666-6666-6666-666666666666",
      name: "Other Kirana",
      latitude: "23.2600000",
      longitude: "77.4130000",
    };
    const { service, listed } = serviceWith({
      isPremium: true,
      nearby: [
        {
          product: {
            ...product,
            id: "77777777-7777-7777-7777-777777777777",
            vendorId: nearbyVendor.id,
            price: "48.00",
          },
          vendor: nearbyVendor,
        },
      ],
    });

    const body = await service.getProduct(product.id, {
      userId: "user-1",
      lat: 23.2599,
      lng: 77.4126,
      radiusMeters: 25000,
    });

    expect(listed().listedHistory).toBe(true);
    expect(listed().listedNearby).toBe(true);
    expect(body.priceHistory).toHaveLength(2);
    expect(body.priceHistory[0]?.effectiveTo).toBe(now.toISOString());
    expect(body.priceHistory[1]?.effectiveTo).toBeNull();
    expect(body.nearbySellers).toHaveLength(1);
    expect(body.nearbySellers[0]).toMatchObject({
      productId: "77777777-7777-7777-7777-777777777777",
      vendorName: "Other Kirana",
      priceMinor: 4800,
    });
  });
});
