import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("customer addresses API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    await app.close();
  });

  async function loginCustomer(phoneSuffix: string) {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({
          message: `9198765${phoneSuffix}`,
          type: "success",
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `test-token-${phoneSuffix}`,
        phone: `98765${phoneSuffix}`,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    const body = loginResponse.json() as { accessToken: string };
    globalThis.fetch = originalFetch;
    return body.accessToken;
  }

  (hasDatabase ? it : it.skip)(
    "POST /v1/me/addresses does not create duplicate rows",
    async () => {
      const token = await loginCustomer("48001");
      const payload = {
        label: "Home",
        addressLine: "24B, Arera Colony",
        city: "Bhopal",
        postalCode: "462016",
        isDefault: true,
      };

      const first = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
        payload,
      });
      expect(first.statusCode).toBe(200);
      const firstId = (first.json() as { id: string }).id;

      const second = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          ...payload,
          label: "Work",
          addressLine: "  24b,   Arera Colony ",
        },
      });
      expect(second.statusCode).toBe(200);
      expect((second.json() as { id: string }).id).toBe(firstId);

      const list = await app.inject({
        method: "GET",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
      });
      expect(list.statusCode).toBe(200);
      const rows = (list.json() as { data: Array<{ id: string }> }).data;
      expect(rows).toHaveLength(1);
      expect(rows[0]?.id).toBe(firstId);
    },
    30_000,
  );
});
