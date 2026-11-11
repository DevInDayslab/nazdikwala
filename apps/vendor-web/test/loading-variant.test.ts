import { describe, expect, it } from "bun:test";

import { loadingVariantForPath } from "@/lib/loading-variant";

describe("loadingVariantForPath", () => {
  it("maps common vendor routes to layout skeletons", () => {
    expect(loadingVariantForPath("/")).toBe("dashboard");
    expect(loadingVariantForPath("/integrations")).toBe("integration");
    expect(loadingVariantForPath("/orders")).toBe("table");
    expect(loadingVariantForPath("/orders/abc-123")).toBe("detail");
    expect(loadingVariantForPath("/store/payment")).toBe("form");
  });
});
