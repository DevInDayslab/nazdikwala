import { describe, expect, test } from "bun:test";

import { generateGloxalShopId } from "../src/services/vendor.service.js";

describe("generateGloxalShopId", () => {
  test("builds the name and phone blocks", () => {
    const id = (name: string) => generateGloxalShopId(name, "+919876543210");
    expect(id("Sharma Medicos")).toBe("GX-SHARMA-543210");
    expect(id("Gupta Medicos")).toBe("GX-GUPTAM-543210");
    expect(id("M/S. New Om Store")).toBe("GX-OMSTOR-543210");
    expect(id("Om")).toBe("GX-OMXXXX-543210");
    expect(id("शर्मा")).toBe("GX-SHOPXX-543210");
  });

  test("breaks ties without changing the length", () => {
    const id = (n: number) => generateGloxalShopId("Sharma", "9876543210", n);
    expect(id(1)).toBe("GX-SHARMA-54321A");
    expect(id(22)).toBe("GX-SHARMA-54321Z");
  });
});
