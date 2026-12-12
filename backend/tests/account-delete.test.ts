import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("DELETE /v1/me", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);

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
    await app.close();
  });

  async function loginCustomer(phoneSuffix: string) {
    const originalFetch = globalThis.fetch;
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({ message: `9198765${phoneSuffix}`, type: "success" }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `delete-test-${phoneSuffix}`,
        phone: `98765${phoneSuffix}`,
      },
    });
    globalThis.fetch = originalFetch;
    expect(loginResponse.statusCode).toBe(200);
    return loginResponse.json() as { accessToken: string; user: { id: string } };
  }

  it(
    "hard-deletes the customer so the same phone can register again",
    async () => {
      if (!hasDatabase || !app.repos) return;

      const suffix = "99001";
      const first = await loginCustomer(suffix);
      const userId = first.user.id;

      const deleteResponse = await app.inject({
        method: "DELETE",
        url: "/v1/me",
        headers: { authorization: `Bearer ${first.accessToken}` },
      });
      expect(deleteResponse.statusCode).toBe(204);

      expect(await app.repos.user.getById(userId)).toBeNull();

      const second = await loginCustomer(suffix);
      expect(second.user.id).not.toBe(userId);
    },
  );
});
