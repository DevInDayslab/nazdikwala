import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("customer ↔ vendor integration", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  const shopLat = 23.2599;
  const shopLng = 77.4126;
  const uniqueSuffix = Date.now().toString().slice(-4);
  const vendorPhone = `98765${uniqueSuffix}0`;
  const customerPhone = `87654${uniqueSuffix}0`;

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
    "onboarded shop appears in discovery and customer orders reach vendor pending list",
    async () => {
      if (!hasDatabase) return;

      const vendorToken = await loginVendor(vendorPhone);
      const shopName = `Onboarded Mart ${uniqueSuffix}`;

      const createVendorResponse = await app.inject({
        method: "POST",
        url: "/v1/vendors",
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: {
          name: shopName,
          latitude: shopLat,
          longitude: shopLng,
          locality: "Integration Colony",
          vendorKind: "SHOP",
          supportsDelivery: true,
          deliveryFee: 20,
          upiId: "shop@upi",
        },
      });
      expect(createVendorResponse.statusCode).toBe(200);
      const vendorBody = createVendorResponse.json() as {
        id: string;
        isVerified: boolean;
      };
      expect(vendorBody.isVerified).toBe(true);

      const discoveryResponse = await app.inject({
        method: "GET",
        url: `/v1/discovery?lat=${shopLat}&lng=${shopLng}&radiusMeters=5000&limit=100`,
      });
      expect(discoveryResponse.statusCode).toBe(200);
      const discovery = discoveryResponse.json() as {
        vendors: Array<{ id: string; name: string }>;
      };
      expect(
        discovery.vendors.some(
          (vendor) => vendor.id === vendorBody.id && vendor.name === shopName,
        ),
      ).toBe(true);

      const productResponse = await app.inject({
        method: "POST",
        url: "/v1/vendors/me/products",
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: {
          name: "Integration Item",
          priceMinor: 15000,
          mrpMinor: 15000,
          isAvailable: true,
        },
      });
      expect(productResponse.statusCode).toBe(200);
      const productId = (productResponse.json() as { id: string }).id;

      const customerToken = await loginCustomer(customerPhone);
      const customerName = "Saksham Kochhar";
      const profileResponse = await app.inject({
        method: "PATCH",
        url: "/v1/me",
        headers: { authorization: `Bearer ${customerToken}` },
        payload: { name: customerName },
      });
      expect(profileResponse.statusCode).toBe(200);

      await app.inject({
        method: "PUT",
        url: "/v1/cart",
        headers: { authorization: `Bearer ${customerToken}` },
        payload: {
          vendorId: vendorBody.id,
          items: [{ productId, quantity: 1 }],
        },
      });

      const addressResponse = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${customerToken}` },
        payload: {
          label: "Home",
          addressLine: "12 Integration Street",
          city: "Bhopal",
          postalCode: "462011",
        },
      });
      expect(addressResponse.statusCode).toBe(200);
      const addressId = (addressResponse.json() as { id: string }).id;

      const orderResponse = await app.inject({
        method: "POST",
        url: "/v1/orders",
        headers: {
          authorization: `Bearer ${customerToken}`,
          "idempotency-key": `integration-order-${uniqueSuffix}`,
        },
        payload: {
          vendorId: vendorBody.id,
          fulfillmentType: "VENDOR_DELIVERY",
          paymentMode: "DIRECT_UPI",
          customerAddressId: addressId,
        },
      });
      expect(orderResponse.statusCode).toBe(200);
      const orderId = (orderResponse.json() as { order: { id: string } }).order
        .id;

      const vendorOrdersResponse = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/orders?status=pending",
        headers: { authorization: `Bearer ${vendorToken}` },
      });
      expect(vendorOrdersResponse.statusCode).toBe(200);
      const pendingOrders = (
        vendorOrdersResponse.json() as {
          data: Array<{
            id: string;
            orderStatus: string;
            customerName: string | null;
          }>;
        }
      ).data;
      expect(
        pendingOrders.some(
          (order) =>
            order.id === orderId &&
            order.orderStatus === "PENDING_VENDOR_ACCEPTANCE" &&
            order.customerName === customerName,
        ),
      ).toBe(true);

      const vendorOrderDetailResponse = await app.inject({
        method: "GET",
        url: `/v1/vendors/me/orders/${orderId}`,
        headers: { authorization: `Bearer ${vendorToken}` },
      });
      expect(vendorOrderDetailResponse.statusCode).toBe(200);
      const vendorOrderDetail = vendorOrderDetailResponse.json() as {
        customerName: string | null;
        customerPhone: string | null;
        customer: { name: string | null; phone: string | null } | null;
      };
      expect(vendorOrderDetail.customerName).toBe(customerName);
      expect(vendorOrderDetail.customer?.name).toBe(customerName);
      expect(vendorOrderDetail.customerPhone).toBe(`+91${customerPhone}`);
      expect(vendorOrderDetail.customer?.phone).toBe(`+91${customerPhone}`);
    },
    60000,
  );
});
