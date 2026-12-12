import { describe, expect, test } from "bun:test";
import type { FastifyRequest } from "fastify";

import { sseCorsHeaders } from "../src/realtime/sse.js";

function requestWithOrigin(origin?: string): FastifyRequest {
  return { headers: { origin } } as FastifyRequest;
}

describe("sseCorsHeaders", () => {
  test("reflects origin when allowlist is empty (dev default)", () => {
    const headers = sseCorsHeaders(
      requestWithOrigin("http://localhost:3002"),
      [],
    );
    expect(headers["Access-Control-Allow-Origin"]).toBe("http://localhost:3002");
    expect(headers["Access-Control-Allow-Credentials"]).toBe("true");
  });

  test("allows origin on explicit allowlist", () => {
    const headers = sseCorsHeaders(requestWithOrigin("http://localhost:3002"), [
      "https://vendor.nazdikwala.com",
      "http://localhost:3002",
    ]);
    expect(headers["Access-Control-Allow-Origin"]).toBe("http://localhost:3002");
  });

  test("omits headers for disallowed origin", () => {
    const headers = sseCorsHeaders(requestWithOrigin("http://evil.example"), [
      "http://localhost:3002",
    ]);
    expect(headers["Access-Control-Allow-Origin"]).toBeUndefined();
  });

  test("asterisk allowlist echoes origin for Authorization-safe CORS", () => {
    const headers = sseCorsHeaders(requestWithOrigin("http://localhost:3002"), [
      "*",
    ]);
    expect(headers["Access-Control-Allow-Origin"]).toBe("http://localhost:3002");
    expect(headers["Access-Control-Allow-Credentials"]).toBe("true");
  });
});
