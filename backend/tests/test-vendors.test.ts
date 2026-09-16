import { describe, expect, it } from "bun:test";

import {
  isTestVendorName,
  vendorNameMatchesQuery,
} from "../src/utils/test-vendors.js";

describe("test vendor names", () => {
  it("hides integration leftover shops from customer discovery", () => {
    expect(isTestVendorName("Ads Shop 1788520468338")).toBe(true);
    expect(isTestVendorName("Catalog Test Shop")).toBe(true);
    expect(isTestVendorName("Master Catalog Shop")).toBe(true);
    expect(isTestVendorName("Ticket Gate 1788602875706")).toBe(true);
    expect(isTestVendorName("Test")).toBe(false);
    expect(isTestVendorName("Smart Bazaar")).toBe(false);
  });

  it("matches a typed shop name without treating locality-only hits as name hits", () => {
    expect(vendorNameMatchesQuery("Test", "test")).toBe(true);
    expect(vendorNameMatchesQuery("Catalog Test Shop", "test")).toBe(true);
    expect(vendorNameMatchesQuery("Ads Shop 1", "test")).toBe(false);
  });
});
