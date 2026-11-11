import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("vendor account delete", () => {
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

  it("deletes vendor, soft-deletes catalog, and frees the phone", async () => {
    if (!hasDatabase) return;

    const phone = `98765${Date.now().toString().slice(-5)}`;

    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    const vendorResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Delete Me Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);

    const productResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Disposable Item",
        priceMinor: 1000,
        mrpMinor: 1000,
        isAvailable: true,
      },
    });
    expect(productResponse.statusCode).toBe(200);
    const product = productResponse.json() as { id: string };

    const deleteResponse = await app.inject({
      method: "DELETE",
      url: "/v1/vendors/me",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(deleteResponse.statusCode).toBe(200);
    expect(deleteResponse.json()).toEqual({ success: true });

    const meAfterDelete = await app.inject({
      method: "GET",
      url: "/v1/vendors/me",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(meAfterDelete.statusCode).toBe(401);

    const deleteAgain = await app.inject({
      method: "DELETE",
      url: "/v1/vendors/me",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(deleteAgain.statusCode).toBe(401);

    const phoneCheck = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/phone/check",
      payload: { phone },
    });
    expect(phoneCheck.statusCode).toBe(200);
    const checkBody = phoneCheck.json() as { allowed: boolean };
    expect(checkBody.allowed).toBe(true);

    const reVerify = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(reVerify.statusCode).toBe(200);

    const { getDb } = await import("../src/db/index.js");
    const db = getDb(process.env.DATABASE_URL!);
    if (db) {
      const { products } = await import("../src/db/schema/index.js");
      const { eq } = await import("drizzle-orm");
      const rows = await db
        .select({ isActive: products.isActive })
        .from(products)
        .where(eq(products.id, product.id))
        .limit(1);
      if (rows[0]) {
        expect(rows[0].isActive).toBe(false);
      }
    }
  }, 30000);
});
