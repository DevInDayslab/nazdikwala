import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import { hashPassword } from "../src/utils/password.js";
import type { FastifyInstance } from "fastify";

describe("master product requests", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const adminEmail = "admin-catalog-request@nazdikwala.test";
  const adminPassword = "test-admin-password-123";
  const adminPhone = "+919999000041";

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";

    app = buildApp();
    await app.ready();

    if (!hasDatabase || !app.repos) return;

    const passwordHash = await hashPassword(adminPassword);
    const existing = await app.repos.auth.findUserByEmail(adminEmail);
    if (existing) {
      await app.repos.auth.upsertAdminUser({
        email: adminEmail,
        passwordHash,
        phone: adminPhone,
        name: "Catalog Request Admin",
      });
      return;
    }
    await app.repos.auth.createUser({
      phone: adminPhone,
      email: adminEmail,
      passwordHash,
      role: "ADMIN",
      name: "Catalog Request Admin",
    });
  }, 30000);

  afterAll(async () => {
    await app.close();
  }, 15000);

  it("registers POST /v1/master-product-requests", async () => {
    if (!app.services) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/master-product-requests",
      payload: {
        name: "Test product",
        description: "Needed in catalogue",
        mrpMinor: 100,
      },
    });
    expect(response.statusCode).toBe(401);
  });

  it("lets a vendor request a missing product and admin approve it", async () => {
    if (!hasDatabase) return;

    const phone = `98766${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/master-product-requests",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Amul Butter 100g",
        description: "Salted butter, 100 gram pack",
        mrpMinor: 4800,
        categorySlug: "grocery-kirana",
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      id: string;
      name: string;
      mrpMinor: number;
      status: string;
      vendorId: string | null;
      imageUrl: string | null;
    };
    expect(created.id).toBeTruthy();
    expect(created.name).toBe("Amul Butter 100g");
    expect(created.mrpMinor).toBe(4800);
    expect(created.status).toBe("PENDING");
    expect(created.vendorId).toBeNull();
    expect(created.imageUrl).toBeNull();

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: { identifier: adminEmail, password: adminPassword },
    });
    expect(loginResponse.statusCode).toBe(200);
    const { accessToken: adminToken } = loginResponse.json() as {
      accessToken: string;
    };

    const listResponse = await app.inject({
      method: "GET",
      url: "/v1/admin/master-product-requests?status=PENDING",
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(listResponse.statusCode).toBe(200);
    const listed = listResponse.json() as { data: Array<{ id: string }> };
    expect(listed.data.some((row) => row.id === created.id)).toBe(true);

    const dashboardResponse = await app.inject({
      method: "GET",
      url: "/v1/admin/dashboard",
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(dashboardResponse.statusCode).toBe(200);
    const dashboard = dashboardResponse.json() as {
      pendingProductRequestCount: number;
    };
    expect(dashboard.pendingProductRequestCount).toBeGreaterThanOrEqual(1);

    const reviewResponse = await app.inject({
      method: "POST",
      url: `/v1/admin/master-product-requests/${created.id}/review`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { status: "APPROVED" },
    });
    expect(reviewResponse.statusCode).toBe(200);
    const reviewed = reviewResponse.json() as {
      status: string;
      masterProductId: string | null;
      masterProduct?: { name: string };
    };
    expect(reviewed.status).toBe("APPROVED");
    expect(reviewed.masterProductId).toBeTruthy();
    expect(reviewed.masterProduct?.name).toBe("Amul Butter 100g");
  }, 30000);
});
