import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("delivery partner API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  it(
    "creates a delivery partner profile and lists assignments",
    async () => {
    if (!hasDatabase) return;

    const phone = `98764${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/delivery/otp/verify",
      payload: { phone, otp: "123456", name: "Rider Test" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    const meResponse = await app.inject({
      method: "GET",
      url: "/v1/delivery/me",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(meResponse.statusCode).toBe(200);
    const me = meResponse.json() as {
      verificationStatus: string;
      availabilityStatus: string;
    };
    expect(me.verificationStatus).toBe("VERIFIED");

    const onlineResponse = await app.inject({
      method: "PATCH",
      url: "/v1/delivery/me/status",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { availabilityStatus: "ONLINE" },
    });
    expect(onlineResponse.statusCode).toBe(200);

    const assignments = await app.inject({
      method: "GET",
      url: "/v1/delivery/me/assignments",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(assignments.statusCode).toBe(200);
    const body = assignments.json() as { data: unknown[] };
    expect(Array.isArray(body.data)).toBe(true);
  },
  20000,
);
});
