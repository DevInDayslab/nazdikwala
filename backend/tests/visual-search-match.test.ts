import { describe, expect, it } from "bun:test";

import {
  productMatchKind,
  rankVisualSearchHits,
  type VisualSearchHit,
} from "../src/utils/visual-search-match.js";

function hit(
  overrides: Partial<VisualSearchHit> & Pick<VisualSearchHit, "productId">,
): VisualSearchHit {
  return {
    vendorId: "v",
    name: overrides.productId,
    isSponsored: false,
    exact: false,
    distanceMeters: 100,
    ...overrides,
  };
}

describe("productMatchKind", () => {
  it("treats a full query inside the product name as exact", () => {
    expect(
      productMatchKind(
        "Amul Taaza Toned Milk 500ml",
        null,
        "Amul Taaza Toned Milk",
        ["milk"],
      ),
    ).toBe("exact");
  });

  it("falls back to related label hits", () => {
    expect(
      productMatchKind("Dove Hair Fall Rescue", "180 ml", "Head & Shoulders", [
        "dove",
        "shampoo",
      ]),
    ).toBe("related");
  });

  it("returns null when nothing overlaps", () => {
    expect(productMatchKind("Basmati Rice", null, "iPhone", ["phone"])).toBe(
      null,
    );
  });
});

describe("rankVisualSearchHits", () => {
  it("ranks sponsored exact before organic exact, then related", () => {
    const ranked = rankVisualSearchHits([
      hit({
        productId: "organic-related",
        isSponsored: false,
        exact: false,
        distanceMeters: 10,
      }),
      hit({
        productId: "organic-exact",
        isSponsored: false,
        exact: true,
        distanceMeters: 20,
      }),
      hit({
        productId: "sponsored-related",
        isSponsored: true,
        exact: false,
        distanceMeters: 80,
      }),
      hit({
        productId: "sponsored-exact",
        isSponsored: true,
        exact: true,
        distanceMeters: 90,
      }),
    ]);
    expect(ranked.map((row) => row.productId)).toEqual([
      "sponsored-exact",
      "sponsored-related",
      "organic-exact",
      "organic-related",
    ]);
  });

  it("caps at 12", () => {
    const ranked = rankVisualSearchHits(
      Array.from({ length: 20 }, (_, i) =>
        hit({ productId: `p${i}`, distanceMeters: i }),
      ),
    );
    expect(ranked).toHaveLength(12);
  });
});
