import { describe, expect, it } from "bun:test";

import { isPgUniqueViolation } from "../src/utils/errors.js";

describe("isPgUniqueViolation", () => {
  it("detects a raw Postgres unique error", () => {
    expect(isPgUniqueViolation({ code: "23505" })).toBe(true);
  });

  it("detects a Drizzle-wrapped unique error", () => {
    const wrapped = Object.assign(new Error("Failed query: update users"), {
      cause: { code: "23505", message: "duplicate key value" },
    });
    expect(isPgUniqueViolation(wrapped)).toBe(true);
  });

  it("ignores other errors", () => {
    expect(isPgUniqueViolation({ code: "23503" })).toBe(false);
    expect(isPgUniqueViolation(new Error("Failed query:"))).toBe(false);
    expect(isPgUniqueViolation(null)).toBe(false);
  });
});
