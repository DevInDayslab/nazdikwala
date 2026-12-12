import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, test } from "bun:test";

import { PLATFORM_CATEGORIES } from "../src/db/seed/platform-categories.js";

const dir = join(dirname(fileURLToPath(import.meta.url)), "../static/categories");

describe("platform category images", () => {
  test("customer-app art is bundled for every seeded slug except maid-labour", () => {
    const missing = PLATFORM_CATEGORIES.filter(
      (category) => !existsSync(join(dir, `${category.slug}.png`)),
    ).map((category) => category.slug);
    expect(missing).toEqual(["maid-labour"]);
  });
});
