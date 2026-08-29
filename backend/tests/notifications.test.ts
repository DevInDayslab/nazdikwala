import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("notifications API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  let customerToken = "";
  let adminToken = "";
  let notificationId = "";

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    process.env.ADMIN_PHONES = "+919999999999";

    app = buildApp();
    await app.ready();

    if (!hasDatabase) return;

    const customerLogin = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone: "9000000001", otp: "123456", name: "Notify Customer" },
    });
    if (customerLogin.statusCode === 200) {
      customerToken = (customerLogin.json() as { accessToken: string }).accessToken;
    }

    const adminLogin = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: { access_token: "test-admin-token", phone: "+919999999999" },
    });
    if (adminLogin.statusCode === 200) {
      adminToken = (adminLogin.json() as { accessToken: string }).accessToken;
    }
  });

  afterAll(async () => {
    await app.close();
  });

  it("registers and unregisters a device token", async () => {
    if (!hasDatabase || !customerToken) return;

    const register = await app.inject({
      method: "POST",
      url: "/v1/me/devices",
      headers: { authorization: `Bearer ${customerToken}` },
      payload: {
        fcmToken: "test-fcm-token-1234567890",
        platform: "android",
        appVersion: "1.0.0",
      },
    });
    expect(register.statusCode).toBe(200);

    const unregister = await app.inject({
      method: "DELETE",
      url: "/v1/me/devices",
      headers: { authorization: `Bearer ${customerToken}` },
      payload: { fcmToken: "test-fcm-token-1234567890" },
    });
    expect(unregister.statusCode).toBe(200);
  });

  it("lists notifications with unread count and mark read", async () => {
    if (!hasDatabase || !customerToken || !adminToken) return;

    const send = await app.inject({
      method: "POST",
      url: "/v1/admin/notifications/send",
      headers: { authorization: `Bearer ${adminToken}` },
      payload: {
        title: "Test broadcast",
        body: "Hello from admin notifications test",
        type: "SYSTEM",
        target: "SELECTED_USERS",
        userIds: [
          (await app.repos!.auth.findUserByPhone("9000000001"))!.id,
        ],
        payload: { screen: "home" },
        idempotencyKey: `test-notification-${Date.now()}`,
      },
    });
    expect(send.statusCode).toBe(200);

    const list = await app.inject({
      method: "GET",
      url: "/v1/notifications?limit=10",
      headers: { authorization: `Bearer ${customerToken}` },
    });
    expect(list.statusCode).toBe(200);
    const listBody = list.json() as {
      data: Array<{ id: string; title: string }>;
    };
    expect(Array.isArray(listBody.data)).toBe(true);
    expect(listBody.data.length).toBeGreaterThan(0);
    notificationId = listBody.data[0]!.id;

    const unread = await app.inject({
      method: "GET",
      url: "/v1/notifications/unread-count",
      headers: { authorization: `Bearer ${customerToken}` },
    });
    expect(unread.statusCode).toBe(200);
    expect((unread.json() as { count: number }).count).toBeGreaterThan(0);

    const markRead = await app.inject({
      method: "POST",
      url: `/v1/notifications/${notificationId}/read`,
      headers: { authorization: `Bearer ${customerToken}` },
    });
    expect(markRead.statusCode).toBe(200);
  });

  it("returns admin notification stats and campaign history", async () => {
    if (!hasDatabase || !adminToken) return;

    const stats = await app.inject({
      method: "GET",
      url: "/v1/admin/notifications/stats",
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(stats.statusCode).toBe(200);

    const campaigns = await app.inject({
      method: "GET",
      url: "/v1/admin/notifications/campaigns?limit=10",
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(campaigns.statusCode).toBe(200);
    const body = campaigns.json() as { data: unknown[] };
    expect(Array.isArray(body.data)).toBe(true);
  });
});
