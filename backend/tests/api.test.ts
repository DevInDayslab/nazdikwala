import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("v1 API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  it("returns categories when database is configured", async () => {
    if (!hasDatabase) {
      expect(app.services).toBeUndefined();
      return;
    }

    const response = await app.inject({
      method: "GET",
      url: "/v1/categories",
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { data: unknown[] };
    expect(Array.isArray(body.data)).toBe(true);
  });

  it("authenticates with dev OTP flow", async () => {
    if (!hasDatabase) return;

    const phone = "+919876543210";

    await app.inject({
      method: "POST",
      url: "/v1/auth/otp/request",
      payload: { phone },
    });

    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone, otp: "1234", name: "Test User" },
    });

    expect(verifyResponse.statusCode).toBe(200);
    const body = verifyResponse.json() as {
      accessToken: string;
      user: { phone: string };
    };
    expect(body.accessToken).toBeTruthy();
    expect(body.user.phone).toBe(phone);

    const meResponse = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${body.accessToken}` },
    });

    expect(meResponse.statusCode).toBe(200);
  });
});
