import { describe, expect, test } from "bun:test";

import {
  corsHeadersForOrigin,
  resolveAllowedCorsOrigin,
} from "../src/http/cors-origin.js";

describe("resolveAllowedCorsOrigin", () => {
  test("empty allowlist reflects any origin (dev default)", () => {
    expect(
      resolveAllowedCorsOrigin("https://vendor-web-zeta.vercel.app", []),
    ).toBe("https://vendor-web-zeta.vercel.app");
  });

  test("asterisk allowlist reflects request origin (not literal *)", () => {
    expect(
      resolveAllowedCorsOrigin("https://vendor-web-zeta.vercel.app", ["*"]),
    ).toBe("https://vendor-web-zeta.vercel.app");
  });

  test("explicit allowlist", () => {
    expect(
      resolveAllowedCorsOrigin("http://localhost:3002", [
        "http://localhost:3002",
      ]),
    ).toBe("http://localhost:3002");
    expect(
      resolveAllowedCorsOrigin("http://evil.example", ["http://localhost:3002"]),
    ).toBeNull();
  });
});

describe("corsHeadersForOrigin", () => {
  test("never emits Access-Control-Allow-Origin: *", () => {
    const headers = corsHeadersForOrigin(
      "https://vendor-web-zeta.vercel.app",
      ["*"],
    );
    expect(headers["Access-Control-Allow-Origin"]).toBe(
      "https://vendor-web-zeta.vercel.app",
    );
    expect(headers["Access-Control-Allow-Credentials"]).toBe("true");
  });
});
