import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import type { FastifyInstance } from "fastify";

import { buildApp } from "../src/app.js";
import {
  createVendorBodySchema,
  vendorPaymentProfileBodySchema,
} from "../src/validators/index.js";

const mediaPath = "/v1/media/2f5b745a-0db6-4708-93e3-af54d6635418/content";

describe("vendor payment QR validators", () => {
  it("accepts API-relative media paths and https QR URLs", () => {
    expect(
      vendorPaymentProfileBodySchema.safeParse({
        paymentFlow: "DIRECT_UPI",
        upiId: "shop@upi",
        upiQrUrl: mediaPath,
      }).success,
    ).toBe(true);
    expect(
      vendorPaymentProfileBodySchema.safeParse({
        paymentFlow: "DIRECT_UPI",
        upiId: "shop@upi",
        upiQrUrl: "https://cdn.example.com/qr.png",
      }).success,
    ).toBe(true);
    expect(
      createVendorBodySchema.safeParse({
        name: "QR Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        upiId: "shop@upi",
        upiQrUrl: mediaPath,
      }).success,
    ).toBe(true);
  });

  it("accepts omitting or clearing upiQrUrl, rejects junk", () => {
    expect(
      vendorPaymentProfileBodySchema.safeParse({
        paymentFlow: "DIRECT_UPI",
        upiId: "shop@upi",
      }).success,
    ).toBe(true);
    expect(
      vendorPaymentProfileBodySchema.safeParse({
        paymentFlow: "DIRECT_UPI",
        upiId: "shop@upi",
        upiQrUrl: null,
      }).success,
    ).toBe(true);
    expect(
      vendorPaymentProfileBodySchema.safeParse({
        paymentFlow: "DIRECT_UPI",
        upiId: "shop@upi",
        upiQrUrl: "not-a-url",
      }).success,
    ).toBe(false);
  });
});

describe("vendor payment QR persistence", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    app = buildApp();
    await app.ready();
  }, 30000);

  afterAll(async () => {
    await app.close();
  }, 15000);

  it("stores QR on create, keeps it when omitted, and clears when null", async () => {
    if (!hasDatabase || !app.services) return;

    const phone = `98761${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "QR Test Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
        upiId: "qrshop@upi",
        upiQrUrl: mediaPath,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      paymentProfile: { upiId: string | null; upiQrUrl: string | null };
    };
    expect(created.paymentProfile.upiId).toBe("qrshop@upi");
    expect(created.paymentProfile.upiQrUrl).toBe(mediaPath);

    const omitResponse = await app.inject({
      method: "PATCH",
      url: "/v1/vendors/me/payment-profile",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        paymentFlow: "DIRECT_UPI",
        upiId: "qrshop@upi",
      },
    });
    expect(omitResponse.statusCode).toBe(200);
    const omitted = omitResponse.json() as {
      paymentProfile: { upiQrUrl: string | null };
    };
    expect(omitted.paymentProfile.upiQrUrl).toBe(mediaPath);

    const clearResponse = await app.inject({
      method: "PATCH",
      url: "/v1/vendors/me/payment-profile",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        paymentFlow: "DIRECT_UPI",
        upiId: "qrshop@upi",
        upiQrUrl: null,
      },
    });
    expect(clearResponse.statusCode).toBe(200);
    const cleared = clearResponse.json() as {
      paymentProfile: { upiQrUrl: string | null };
    };
    expect(cleared.paymentProfile.upiQrUrl).toBeNull();
  }, 30000);
});
