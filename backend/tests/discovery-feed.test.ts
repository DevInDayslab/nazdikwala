import { describe, expect, it } from "bun:test";

import {
  assembleTenSellerFeed,
  isAllowedSearchProductShop,
  isSearchDiscovery,
  pageSearchSurfaceVendors,
  rankSearchVendors,
  relevanceScore,
  resolveDiscoveryRadius,
  SEARCH_FREE_SHOP_LIMIT,
  SEARCH_LOCALITY_RADIUS_METERS,
} from "../src/services/discovery.service.js";

function entry(
  id: string,
  options: { favorite?: boolean; owner?: string | null } = {},
) {
  return {
    vendor: {
      id,
      ownerUserId: options.owner ?? null,
      name: id,
    },
    distanceMeters: 100,
    isFavorite: options.favorite === true,
    isOpenNow: true,
  };
}

describe("assembleTenSellerFeed", () => {
  it("backfills organic slots up to the requested limit", () => {
    const entries = Array.from({ length: 12 }, (_, index) =>
      entry(`shop-${index}`),
    );

    const assembled = assembleTenSellerFeed(
      entries as never,
      10,
      false,
      new Set(),
    );

    expect(assembled.vendors.map((row) => row.vendor.id)).toEqual(
      Array.from({ length: 10 }, (_, index) => `shop-${index}`),
    );
  });

  it("returns every candidate when the requested limit covers the pool", () => {
    const entries = Array.from({ length: 12 }, (_, index) =>
      entry(`shop-${index}`),
    );

    const assembled = assembleTenSellerFeed(
      entries as never,
      100,
      false,
      new Set(),
    );

    expect(assembled.vendors).toHaveLength(12);
  });

  it("keeps favorite and sponsored caps and fills the rest organically", () => {
    const entries = [
      entry("fav-1", { favorite: true }),
      entry("fav-2", { favorite: true }),
      entry("seed-1"),
      entry("seed-2"),
      entry("seed-3"),
      entry("owned-shop", { owner: "user-1" }),
      entry("seed-4"),
    ];

    const assembled = assembleTenSellerFeed(
      entries as never,
      10,
      false,
      new Set(["sponsored-missing"]),
    );

    expect(assembled.vendors.map((row) => row.vendor.id)).toEqual([
      "fav-1",
      "fav-2",
      "seed-1",
      "seed-2",
      "seed-3",
      "owned-shop",
      "seed-4",
    ]);
  });
});

describe("rankSearchVendors", () => {
  it("prefers exact then prefix then contains, then nearer shops", () => {
    const ranked = rankSearchVendors(
      [
        { vendor: { name: "City Mart" }, distanceMeters: 80 },
        { vendor: { name: "Fresh Mart Plus" }, distanceMeters: 40 },
        { vendor: { name: "Fresh Mart" }, distanceMeters: 300 },
        { vendor: { name: "Fresh Mart" }, distanceMeters: 90 },
      ],
      "fresh mart",
    );

    expect(ranked.map((row) => `${row.vendor.name}:${row.distanceMeters}`)).toEqual([
      "Fresh Mart:90",
      "Fresh Mart:300",
      "Fresh Mart Plus:40",
      "City Mart:80",
    ]);
  });
});

describe("isSearchDiscovery", () => {
  it("treats a typed query as search even without surface=search", () => {
    expect(isSearchDiscovery({ query: "milk" })).toBe(true);
    expect(isSearchDiscovery({ surface: "home", query: " milk " })).toBe(true);
    expect(isSearchDiscovery({ surface: "search" })).toBe(true);
    expect(isSearchDiscovery({ surface: "home" })).toBe(false);
    expect(isSearchDiscovery({})).toBe(false);
  });
});

describe("resolveDiscoveryRadius", () => {
  it("caps free search and browse at 5 km", () => {
    expect(
      resolveDiscoveryRadius({
        surface: "search",
        radiusMeters: 50000,
        isPremium: false,
      }),
    ).toBe(SEARCH_LOCALITY_RADIUS_METERS);
    expect(
      resolveDiscoveryRadius({
        radiusMeters: 50000,
        isPremium: false,
        query: "atta",
      }),
    ).toBe(SEARCH_LOCALITY_RADIUS_METERS);
    expect(
      resolveDiscoveryRadius({
        surface: "home",
        radiusMeters: 50000,
        isPremium: false,
      }),
    ).toBe(SEARCH_LOCALITY_RADIUS_METERS);
  });

  it("honors premium custom radius on search and browse", () => {
    expect(
      resolveDiscoveryRadius({
        surface: "search",
        radiusMeters: 25000,
        isPremium: true,
      }),
    ).toBe(25000);
    expect(
      resolveDiscoveryRadius({
        surface: "search",
        radiusMeters: 50000,
        isPremium: true,
        query: "atta",
      }),
    ).toBe(50000);
    expect(
      resolveDiscoveryRadius({
        surface: "search",
        radiusMeters: 5000,
        isPremium: true,
      }),
    ).toBe(5000);
    expect(
      resolveDiscoveryRadius({
        surface: "home",
        radiusMeters: 15000,
        isPremium: true,
      }),
    ).toBe(15000);
  });
});

describe("pageSearchSurfaceVendors", () => {
  it("returns the 10 nearest shops for free users and omits the rest", () => {
    const entries = Array.from({ length: 12 }, (_, index) => ({
      id: `shop-${index}`,
      distanceMeters: 4000 - index * 100,
    }));

    const paged = pageSearchSurfaceVendors(entries, {
      isPremium: false,
      limit: 100,
      cursor: "10",
    });

    expect(paged.vendors).toHaveLength(SEARCH_FREE_SHOP_LIMIT);
    expect(paged.vendors.map((row) => row.id)).toEqual([
      "shop-11",
      "shop-10",
      "shop-9",
      "shop-8",
      "shop-7",
      "shop-6",
      "shop-5",
      "shop-4",
      "shop-3",
      "shop-2",
    ]);
    expect(paged.vendors.some((row) => row.id === "shop-0")).toBe(false);
    expect(paged.total).toBe(12);
    expect(paged.nextCursor).toBeUndefined();
  });

  it("returns every in-radius shop for premium without a free cap", () => {
    const entries = Array.from({ length: 12 }, (_, index) => ({
      id: `shop-${index}`,
      distanceMeters: 100 + index,
    }));

    const paged = pageSearchSurfaceVendors(entries, {
      isPremium: true,
      limit: 100,
    });

    expect(paged.vendors).toHaveLength(12);
    expect(paged.total).toBe(12);
    expect(paged.nextCursor).toBeUndefined();
  });
});

describe("isAllowedSearchProductShop", () => {
  const allowed = new Set(["shop-1", "shop-2"]);

  it("keeps free-user product hits inside the 10 nearest shops", () => {
    expect(
      isAllowedSearchProductShop({
        vendorId: "shop-1",
        distanceMeters: 400,
        radiusMeters: SEARCH_LOCALITY_RADIUS_METERS,
        isPremium: false,
        allowedVendorIds: allowed,
      }),
    ).toBe(true);
    expect(
      isAllowedSearchProductShop({
        vendorId: "shop-99",
        distanceMeters: 200,
        radiusMeters: SEARCH_LOCALITY_RADIUS_METERS,
        isPremium: false,
        allowedVendorIds: allowed,
      }),
    ).toBe(false);
  });

  it("drops product hits outside the resolved radius for everyone", () => {
    expect(
      isAllowedSearchProductShop({
        vendorId: "shop-1",
        distanceMeters: 6000,
        radiusMeters: SEARCH_LOCALITY_RADIUS_METERS,
        isPremium: true,
        allowedVendorIds: allowed,
      }),
    ).toBe(false);
  });

  it("lets premium product hits use any in-radius shop", () => {
    expect(
      isAllowedSearchProductShop({
        vendorId: "shop-99",
        distanceMeters: 800,
        radiusMeters: SEARCH_LOCALITY_RADIUS_METERS,
        isPremium: true,
        allowedVendorIds: allowed,
      }),
    ).toBe(true);
  });
});

describe("relevanceScore", () => {
  const base = { radiusMeters: 5000, completedOrders: 0, maxCompletedOrders: 0 };

  it("ranks a 5-star shop 400m away above a 3-star shop 100m away", () => {
    const far = relevanceScore({ ...base, ratingAverage: 5, distanceMeters: 400 });
    const near = relevanceScore({ ...base, ratingAverage: 3, distanceMeters: 100 });
    expect(far).toBeGreaterThan(near);
  });

  it("stays between 0 and 1 and handles a shop at the radius edge", () => {
    const edge = relevanceScore({
      ratingAverage: 0,
      distanceMeters: 5000,
      radiusMeters: 5000,
      completedOrders: 0,
      maxCompletedOrders: 0,
    });
    expect(edge).toBe(0);
  });
});
