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
});
