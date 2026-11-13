import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import { hashPassword } from "../src/utils/password.js";
import type { FastifyInstance } from "fastify";

describe("admin authentication", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const adminEmail = "admin-auth-test@nazdikwala.test";
  const adminPassword = "test-admin-password-123";
  const adminPhone = "+919999000001";

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";

    app = buildApp();
    await app.ready();

    if (!hasDatabase || !app.repos) {
      return;
    }

    const passwordHash = await hashPassword(adminPassword);
    const existing = await app.repos.auth.findUserByEmail(adminEmail);
    if (existing) {
      if (existing.role !== "ADMIN") {
        throw new Error("Test admin email is used by a non-admin account");
      }
      await app.repos.auth.upsertAdminUser({
        email: adminEmail,
        passwordHash,
        phone: adminPhone,
        name: "Test Admin",
      });
      return;
    }

    await app.repos.auth.createUser({
      phone: adminPhone,
      email: adminEmail,
      passwordHash,
      role: "ADMIN",
      name: "Test Admin",
    });
  });

  afterAll(async () => {
    await app.close();
  });

  it("logs in with email and password", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: {
        identifier: adminEmail,
        password: adminPassword,
      },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      accessToken: string;
      refreshToken: string;
      tokenType: string;
      expiresIn: number;
      user: { role: string; email: string | null };
    };
    expect(body.accessToken).toBeTruthy();
    expect(body.refreshToken).toBeTruthy();
    expect(body.tokenType).toBe("Bearer");
    expect(body.user.role).toBe("ADMIN");
    expect(body.user.email).toBe(adminEmail);
  });

  it("rejects invalid admin credentials", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: {
        identifier: adminEmail,
        password: "wrong-password",
      },
    });

    expect(response.statusCode).toBe(401);
  });

  it(
    "allows admin access to protected admin routes",
    async () => {
      if (!hasDatabase) return;

      const loginResponse = await app.inject({
        method: "POST",
        url: "/v1/admin/auth/login",
        payload: {
          identifier: adminEmail,
          password: adminPassword,
        },
      });
      const { accessToken } = loginResponse.json() as { accessToken: string };

      const dashboardResponse = await app.inject({
        method: "GET",
        url: "/v1/admin/dashboard",
        headers: { authorization: `Bearer ${accessToken}` },
      });

      expect(dashboardResponse.statusCode).toBe(200);
    },
    15000,
  );

  it("blocks admin tokens from customer and vendor APIs", async () => {
    if (!hasDatabase) return;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: {
        identifier: adminEmail,
        password: adminPassword,
      },
    });
    const { accessToken } = loginResponse.json() as { accessToken: string };
    const headers = { authorization: `Bearer ${accessToken}` };

    const cartResponse = await app.inject({
      method: "GET",
      url: "/v1/cart",
      headers,
    });
    expect(cartResponse.statusCode).toBe(403);

    const vendorResponse = await app.inject({
      method: "GET",
      url: "/v1/vendors/me",
      headers,
    });
    expect(vendorResponse.statusCode).toBe(403);
  });

  it(
    "supports refresh and logout",
    async () => {
      if (!hasDatabase) return;

      const loginResponse = await app.inject({
        method: "POST",
        url: "/v1/admin/auth/login",
        payload: {
          identifier: adminEmail,
          password: adminPassword,
        },
      });
      const { accessToken, refreshToken } = loginResponse.json() as {
        accessToken: string;
        refreshToken: string;
      };

      const refreshResponse = await app.inject({
        method: "POST",
        url: "/v1/auth/refresh",
        payload: { refreshToken },
      });
      expect(refreshResponse.statusCode).toBe(200);
      const refreshed = refreshResponse.json() as {
        accessToken: string;
        refreshToken: string;
      };
      expect(refreshed.accessToken).toBeTruthy();
      expect(refreshed.accessToken).not.toBe(accessToken);
      expect(refreshed.refreshToken).toBe(refreshToken);

      const secondRefresh = await app.inject({
        method: "POST",
        url: "/v1/auth/refresh",
        payload: { refreshToken },
      });
      expect(secondRefresh.statusCode).toBe(200);

      const logoutResponse = await app.inject({
        method: "POST",
        url: "/v1/auth/logout",
        payload: { refreshToken: refreshed.refreshToken },
      });
      expect(logoutResponse.statusCode).toBe(200);

      const dashboardResponse = await app.inject({
        method: "GET",
        url: "/v1/admin/dashboard",
        headers: { authorization: `Bearer ${refreshed.accessToken}` },
      });
      expect(dashboardResponse.statusCode).toBe(200);
    },
    15000,
  );

  it(
    "lists vendor shop name on admin users",
    async () => {
      if (!hasDatabase) return;

      const shopName = `Admin Users Shop ${Date.now()}`;
      const vendorPhone = `98765${Date.now().toString().slice(-5)}`;
      const verifyResponse = await app.inject({
        method: "POST",
        url: "/v1/auth/vendor/otp/verify",
        payload: { phone: vendorPhone, otp: "123456" },
      });
      expect(verifyResponse.statusCode).toBe(200);
      const { accessToken: vendorToken } = verifyResponse.json() as {
        accessToken: string;
      };

      const vendorResponse = await app.inject({
        method: "POST",
        url: "/v1/vendors",
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: {
          name: shopName,
          latitude: 23.2599,
          longitude: 77.4126,
          locality: "Admin Users Area",
          vendorKind: "SHOP",
        },
      });
      expect(vendorResponse.statusCode).toBe(200);

      const loginResponse = await app.inject({
        method: "POST",
        url: "/v1/admin/auth/login",
        payload: {
          identifier: adminEmail,
          password: adminPassword,
        },
      });
      const { accessToken } = loginResponse.json() as { accessToken: string };

      const listResponse = await app.inject({
        method: "GET",
        url: `/v1/admin/users?role=VENDOR&search=${encodeURIComponent(shopName)}`,
        headers: { authorization: `Bearer ${accessToken}` },
      });
      expect(listResponse.statusCode).toBe(200);
      const listBody = listResponse.json() as {
        data: Array<{ id: string; shopName: string | null; phone: string }>;
      };
      const listed = listBody.data.find((user) => user.phone.endsWith(vendorPhone));
      expect(listed?.shopName).toBe(shopName);

      const detailResponse = await app.inject({
        method: "GET",
        url: `/v1/admin/users/${listed!.id}`,
        headers: { authorization: `Bearer ${accessToken}` },
      });
      expect(detailResponse.statusCode).toBe(200);
      const detailBody = detailResponse.json() as {
        user: { shopName: string | null };
      };
      expect(detailBody.user.shopName).toBe(shopName);
    },
    20000,
  );

  it(
    "blocks a customer from signing in again",
    async () => {
      if (!hasDatabase) return;

      const customerPhone = `91234${Date.now().toString().slice(-5)}`;
      const verifyResponse = await app.inject({
        method: "POST",
        url: "/v1/auth/otp/verify",
        payload: { phone: customerPhone, otp: "123456" },
      });
      expect(verifyResponse.statusCode).toBe(200);
      const { user } = verifyResponse.json() as { user: { id: string } };

      const loginResponse = await app.inject({
        method: "POST",
        url: "/v1/admin/auth/login",
        payload: {
          identifier: adminEmail,
          password: adminPassword,
        },
      });
      const { accessToken } = loginResponse.json() as { accessToken: string };

      const blockResponse = await app.inject({
        method: "PATCH",
        url: `/v1/admin/users/${user.id}/status`,
        headers: { authorization: `Bearer ${accessToken}` },
        payload: { isActive: false },
      });
      expect(blockResponse.statusCode).toBe(200);

      const blockedLogin = await app.inject({
        method: "POST",
        url: "/v1/auth/otp/verify",
        payload: { phone: customerPhone, otp: "123456" },
      });
      expect(blockedLogin.statusCode).toBe(403);
      const blockedBody = blockedLogin.json() as { code: string; message: string };
      expect(blockedBody.code).toBe("ACCOUNT_DISABLED");
      expect(blockedBody.message.toLowerCase()).toContain("disabled");
    },
    15000,
  );
});
