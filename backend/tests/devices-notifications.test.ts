import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("devices and notification inbox", () => {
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
        JSON.stringify({ message: `9198333${phoneSuffix}`, type: "success" }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `dev-token-${phoneSuffix}`,
        phone: `98333${phoneSuffix}`,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    globalThis.fetch = originalFetch;
    return loginResponse.json() as { accessToken: string; user: { id: string } };
  }

  it("registers a device and lists the notification inbox", async () => {
    if (!hasDatabase) return;

    const session = await loginCustomer("66001");
    const token = session.accessToken;

    const register = await app.inject({
      method: "POST",
      url: "/v1/me/devices",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        fcmToken: "local-install-token-abc123",
        platform: "android",
      },
    });
    expect(register.statusCode).toBe(200);

    await app.repos!.notification.create({
      userId: session.user.id,
      type: "SYSTEM",
      title: "Welcome",
      body: "Your inbox is live",
    });

    const inbox = await app.inject({
      method: "GET",
      url: "/v1/notifications",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(inbox.statusCode).toBe(200);
    const body = inbox.json() as {
      data: Array<{ title: string; body: string }>;
    };
    expect(body.data.some((row) => row.title === "Welcome")).toBe(true);

    const markAll = await app.inject({
      method: "POST",
      url: "/v1/notifications/read-all",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(markAll.statusCode).toBe(200);

    const cleared = await app.inject({
      method: "DELETE",
      url: "/v1/notifications",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(cleared.statusCode).toBe(200);

    const empty = await app.inject({
      method: "GET",
      url: "/v1/notifications",
      headers: { authorization: `Bearer ${token}` },
    });
    const emptyBody = empty.json() as { data: unknown[] };
    expect(emptyBody.data).toHaveLength(0);
  }, 30_000);

  it("registers a device for a vendor session", async () => {
    if (!hasDatabase) return;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: {
        phone: "9844466002",
        otp: "123456",
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    const token = (loginResponse.json() as { accessToken: string }).accessToken;

    const register = await app.inject({
      method: "POST",
      url: "/v1/me/devices",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        fcmToken: "vendor-install-token-abc123",
        platform: "android",
      },
    });
    expect(register.statusCode).toBe(200);
  }, 30_000);
});
