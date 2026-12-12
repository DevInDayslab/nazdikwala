import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("vendor report customer", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  const shopLat = 23.2599;
  const shopLng = 77.4126;
  const uniqueSuffix = Date.now().toString().slice(-4);
  const vendorPhone = `98765${uniqueSuffix}9`;
  const customerPhone = `87654${uniqueSuffix}9`;
  const strangerVendorPhone = `98765${uniqueSuffix}8`;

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

  async function loginCustomer(phone: string) {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({
          message: "OTP verified",
          type: "success",
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `integration-token-${phone}`,
        phone,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    return (loginResponse.json() as { accessToken: string }).accessToken;
  }

  async function loginVendor(phone: string) {
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    return (verifyResponse.json() as { accessToken: string }).accessToken;
  }

  it(
    "vendor with a conversation can report a customer; strangers and customers are rejected",
    async () => {
      if (!hasDatabase) return;

      const vendorToken = await loginVendor(vendorPhone);
      const strangerToken = await loginVendor(strangerVendorPhone);

      const createVendorResponse = await app.inject({
        method: "POST",
        url: "/v1/vendors",
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: {
          name: `Report Shop ${uniqueSuffix}`,
          latitude: shopLat,
          longitude: shopLng,
          locality: "Report Colony",
          vendorKind: "SHOP",
          supportsDelivery: true,
          deliveryFee: 20,
          upiId: "shop@upi",
        },
      });
      expect(createVendorResponse.statusCode).toBe(200);
      const vendorId = (createVendorResponse.json() as { id: string }).id;

      const customerToken = await loginCustomer(customerPhone);

      const createConversationResponse = await app.inject({
        method: "POST",
        url: "/v1/conversations",
        headers: { authorization: `Bearer ${customerToken}` },
        payload: { vendorId },
      });
      expect(createConversationResponse.statusCode).toBe(200);

      const vendorListResponse = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/conversations",
        headers: { authorization: `Bearer ${vendorToken}` },
      });
      expect(vendorListResponse.statusCode).toBe(200);
      const thread = (
        vendorListResponse.json() as {
          data: Array<{ customerUserId: string }>;
        }
      ).data[0];
      expect(thread?.customerUserId).toBeDefined();

      const reportResponse = await app.inject({
        method: "POST",
        url: "/v1/reports",
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: {
          reportedUserId: thread!.customerUserId,
          reason: "harassment",
          details: "Integration test report",
        },
      });
      expect(reportResponse.statusCode).toBe(200);
      const report = reportResponse.json() as { id: string; status: string };
      expect(report.status).toBe("PENDING");

      const strangerReportResponse = await app.inject({
        method: "POST",
        url: "/v1/reports",
        headers: { authorization: `Bearer ${strangerToken}` },
        payload: {
          reportedUserId: thread!.customerUserId,
          reason: "fraud",
        },
      });
      expect(strangerReportResponse.statusCode).toBe(403);

      const customerReportResponse = await app.inject({
        method: "POST",
        url: "/v1/reports",
        headers: { authorization: `Bearer ${customerToken}` },
        payload: {
          reportedUserId: thread!.customerUserId,
          reason: "fraud",
        },
      });
      expect(customerReportResponse.statusCode).toBe(403);
    },
    60_000,
  );
});
