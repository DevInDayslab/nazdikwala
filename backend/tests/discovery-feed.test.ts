import { describe, expect, it } from "bun:test";

import {
  assembleTenSellerFeed,
  pageSearchSurfaceVendors,
  rankSearchVendors,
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

describe("resolveDiscoveryRadius", () => {
  it("caps search surface at 5 km for free and premium", () => {
    expect(
      resolveDiscoveryRadius({
        surface: "search",
        radiusMeters: 50000,
        isPremium: false,
      }),
    ).toBe(SEARCH_LOCALITY_RADIUS_METERS);
    expect(
      resolveDiscoveryRadius({
        surface: "search",
        radiusMeters: 50000,
        isPremium: true,
      }),
    ).toBe(SEARCH_LOCALITY_RADIUS_METERS);
  });

  it("still expands home browse radius for premium", () => {
    expect(
      resolveDiscoveryRadius({
        surface: "home",
        radiusMeters: 5000,
        isPremium: true,
      }),
    ).toBe(25000);
    expect(
      resolveDiscoveryRadius({
        radiusMeters: 5000,
        isPremium: false,
      }),
    ).toBe(5000);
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
