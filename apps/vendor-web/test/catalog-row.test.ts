import { describe, expect, it } from "bun:test";

import {
  productGradient,
  productInitials,
  rupeesToMinor,
} from "@/features/catalog/catalog-row";

describe("catalog row helpers", () => {
  it("builds initials from the first two name tokens", () => {
    expect(productInitials("Chair")).toBe("CH");
    expect(productInitials("Maggi 2-Min")).toBe("M2");
    expect(productInitials("Parle-G 100g")).toBe("PG");
    expect(productInitials("  ")).toBe("?");
  });

  it("keeps the same gradient for the same product", () => {
    expect(productGradient("abc")).toBe(productGradient("abc"));
    expect(productGradient("abc")).not.toBe(productGradient("xyz"));
  });

  it("parses a rupee price into paise", () => {
    expect(rupeesToMinor("3000")).toBe(300000);
    expect(rupeesToMinor("₹13.00")).toBe(1300);
    expect(rupeesToMinor("10.5")).toBe(1050);
    expect(rupeesToMinor("")).toBeNull();
    expect(rupeesToMinor("abc")).toBeNull();
    expect(rupeesToMinor("-1")).toBeNull();
  });
});
