import { describe, expect, test } from "bun:test";

import { coverFitSize } from "../src/lib/image-crop-export";

describe("coverFitSize", () => {
  test("covers wide image in square viewport", () => {
    const fitted = coverFitSize(2000, 1000, { width: 300, height: 300 });
    expect(fitted.height).toBe(300);
    expect(fitted.width).toBeGreaterThan(300);
  });

  test("covers tall image in square viewport", () => {
    const fitted = coverFitSize(800, 1600, { width: 300, height: 300 });
    expect(fitted.width).toBe(300);
    expect(fitted.height).toBeGreaterThan(300);
  });
});
