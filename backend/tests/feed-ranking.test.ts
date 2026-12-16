import { describe, expect, it } from "bun:test";

import {
  afterCursor,
  compareRanked,
  decodeFeedCursor,
  encodeFeedCursor,
  injectSponsored,
  productScore,
} from "../src/services/feed.service.js";

const item = (id: string, score: number) => ({
  kind: "shop" as const,
  id,
  score,
});

describe("feed paging", () => {
  it("pages without repeats or gaps, even when scores tie", () => {
    const all = [item("a", 0.9), item("c", 0.5), item("b", 0.5), item("d", 0.1)]
      .sort(compareRanked);
    const first = all.slice(0, 2);
    const cursor = decodeFeedCursor(encodeFeedCursor(first[1]!));
    const second = afterCursor(all, cursor).slice(0, 2);
    expect([...first, ...second].map((i) => i.id)).toEqual(["a", "b", "c", "d"]);
  });

  it("ignores a garbage cursor", () => {
    expect(decodeFeedCursor("%%%")).toBeNull();
  });
});

describe("sponsored injection", () => {
  const organic = Array.from({ length: 13 }, (_, i) => `o${i}`);

  it("adds one card after every 6 items, never two in a row", () => {
    const out = injectSponsored(organic, ["s1", "s2"]);
    expect(out[6]).toBe("s1");
    expect(out[13]).toBe("s2");
    expect(out.filter((x) => x.startsWith("s")).length).toBe(2);
  });

  it("returns the organic feed untouched with no sponsored cards", () => {
    expect(injectSponsored(organic, [])).toEqual(organic);
  });
});

describe("productScore", () => {
  it("prefers a bigger discount at the same distance and rating", () => {
    const base = { distanceMeters: 500, radiusMeters: 5000, ratingAverage: 4 };
    expect(productScore({ ...base, discountPct: 30 })).toBeGreaterThan(
      productScore({ ...base, discountPct: 0 }),
    );
  });
});
