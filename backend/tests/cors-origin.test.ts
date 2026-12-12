import { describe, expect, test } from "bun:test";
import type { FastifyInstance } from "fastify";

import { buildApp } from "../src/app.js";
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

describe("CORS preflight for browser admin APIs", () => {
  let app: FastifyInstance;

  test("allows PATCH for admin user status updates", async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    app = buildApp();
    await app.ready();

    const response = await app.inject({
      method: "OPTIONS",
      url: "/v1/admin/users/00000000-0000-0000-0000-000000000001/status",
      headers: {
        origin: "http://localhost:3003",
        "access-control-request-method": "PATCH",
        "access-control-request-headers": "authorization,content-type",
      },
    });

    expect(response.statusCode).toBe(204);
    const methods = String(response.headers["access-control-allow-methods"] ?? "");
    expect(methods.toUpperCase()).toContain("PATCH");

    await app.close();
  });
});
