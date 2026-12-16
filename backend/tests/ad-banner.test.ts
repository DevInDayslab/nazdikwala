import { describe, expect, test } from "bun:test";

import {
  adBannerDesignSchema,
  adCreativeChanged,
} from "../src/validators/ad-banner.js";

describe("vendor banner design", () => {
  const template = { mode: "TEMPLATE", templateId: "offer", color: "#0F766E" };

  test("templates use the palette and keep text short", () => {
    expect(adBannerDesignSchema.safeParse(template).success).toBe(true);
    expect(
      adBannerDesignSchema.safeParse({ ...template, color: "#FFFFFF" }).success,
    ).toBe(false);
    expect(
      adBannerDesignSchema.safeParse({ ...template, offer: "123456789" })
        .success,
    ).toBe(false);
    expect(
      adBannerDesignSchema.safeParse({ mode: "POSTER", color: "#ABCDEF" })
        .success,
    ).toBe(true);
  });

  test("changing what customers see needs a new review", () => {
    const ad = { title: "Sale", imageUrl: "/a.png", design: null };
    expect(adCreativeChanged(ad, {})).toBe(false);
    expect(adCreativeChanged(ad, { title: "Sale" })).toBe(false);
    expect(adCreativeChanged(ad, { imageUrl: "/b.png" })).toBe(true);
  });
});
