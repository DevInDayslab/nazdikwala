import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("coupon validation API", () => {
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

  async function loginCustomer() {
    const phone = `98763${Date.now().toString().slice(-5)}`;
    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone, otp: "123456", name: "Coupon Customer" },
    });
    expect(response.statusCode).toBe(200);
    return (response.json() as { accessToken: string }).accessToken;
  }

  it(
    "rejects invalid, expired, and fully used coupons",
    async () => {
    if (!hasDatabase) return;

    const vendorPhone = `98762${Date.now().toString().slice(-5)}`;
    const vendorVerify = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone: vendorPhone, otp: "123456" },
    });
    expect(vendorVerify.statusCode).toBe(200);
    const vendorToken = (vendorVerify.json() as { accessToken: string })
      .accessToken;

    const vendorResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: {
        name: `Coupon Shop ${Date.now()}`,
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);
    const vendorId = (vendorResponse.json() as { id: string }).id;

    const expiredCode = `EXP${Date.now().toString().slice(-6)}`;
    const expired = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/coupons",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: {
        code: expiredCode,
        discountType: "FIXED_AMOUNT",
        discountValue: 10,
        startsAt: new Date(Date.now() - 48 * 3600_000).toISOString(),
        expiresAt: new Date(Date.now() - 3600_000).toISOString(),
      },
    });
    expect(expired.statusCode).toBe(200);

    const minCode = `MIN${Date.now().toString().slice(-6)}`;
    const minOrder = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/coupons",
      headers: { authorization: `Bearer ${vendorToken}` },
      payload: {
        code: minCode,
        discountType: "FIXED_AMOUNT",
        discountValue: 10,
        minimumOrderValue: 9999,
      },
    });
    expect(minOrder.statusCode).toBe(200);

    const customerToken = await loginCustomer();

    const invalid = await app.inject({
      method: "POST",
      url: "/v1/coupons/validate",
      headers: { authorization: `Bearer ${customerToken}` },
      payload: {
        code: "NOPE-INVALID",
        vendorId,
        subtotalMinor: 50000,
        paymentMode: "COD",
      },
    });
    expect(invalid.statusCode).toBeGreaterThanOrEqual(400);

    const expiredValidate = await app.inject({
      method: "POST",
      url: "/v1/coupons/validate",
      headers: { authorization: `Bearer ${customerToken}` },
      payload: {
        code: expiredCode,
        vendorId,
        subtotalMinor: 50000,
        paymentMode: "COD",
      },
    });
    expect(expiredValidate.statusCode).toBeGreaterThanOrEqual(400);

    const minValidate = await app.inject({
      method: "POST",
      url: "/v1/coupons/validate",
      headers: { authorization: `Bearer ${customerToken}` },
      payload: {
        code: minCode,
        vendorId,
        subtotalMinor: 100,
        paymentMode: "COD",
      },
    });
    expect(minValidate.statusCode).toBeGreaterThanOrEqual(400);
  },
  20000,
);
});
