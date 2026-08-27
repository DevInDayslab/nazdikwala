import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("orders API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  let discoveryLat = Number.parseFloat(process.env.SEED_LAT ?? "23.2599");
  let discoveryLng = Number.parseFloat(process.env.SEED_LNG ?? "77.4126");

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";

    app = buildApp();
    await app.ready();

    if (hasDatabase && app.repos) {
      const vendors = await app.repos.vendor.discoverCandidates({
        minLat: -90,
        maxLat: 90,
        minLng: -180,
        maxLng: 180,
      });
      const anchor =
        vendors.find((vendor) => vendor.name === "Punjabi Dhaba") ??
        vendors[0];
      if (anchor?.latitude && anchor?.longitude) {
        discoveryLat = Number(anchor.latitude);
        discoveryLng = Number(anchor.longitude);
      }
    }
  });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    await app.close();
  });

  async function loginCustomer(phoneSuffix: string) {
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
        access_token: `test-token-${phoneSuffix}`,
        phone: `98765${phoneSuffix}`,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    const body = loginResponse.json() as { accessToken: string };
    return body.accessToken;
  }

  it(
    "creates order with revalidated prices and vendor acceptance window",
    async () => {
      if (!hasDatabase) return;

      const token = await loginCustomer("43210");
      const discovery = await app.inject({
        method: "GET",
        url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
      });
      const shop = (
        discovery.json() as {
          vendors: Array<{ id: string; name: string }>;
        }
      ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
      expect(shop).toBeTruthy();

      const catalogue = await app.inject({
        method: "GET",
        url: `/v1/vendors/${shop!.id}/catalogue`,
      });
      const product = (
        catalogue.json() as {
          products: Array<{ id: string }>;
        }
      ).products[0];
      expect(product).toBeTruthy();

      const cartPut = await app.inject({
        method: "PUT",
        url: "/v1/cart",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          vendorId: shop!.id,
          items: [{ productId: product!.id, quantity: 1 }],
        },
      });
      expect(cartPut.statusCode).toBe(200);

      const addressResponse = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          label: "Home",
          addressLine: "12 MP Nagar",
          city: "Bhopal",
          postalCode: "462011",
        },
      });
      expect(addressResponse.statusCode).toBe(200);
      const addressId = (addressResponse.json() as { id: string }).id;

      const createResponse = await app.inject({
        method: "POST",
        url: "/v1/orders",
        headers: {
          authorization: `Bearer ${token}`,
          "idempotency-key": `order-test-${Date.now()}`,
        },
        payload: {
          vendorId: shop!.id,
          fulfillmentType: "VENDOR_DELIVERY",
          paymentMode: "DIRECT_UPI",
          customerAddressId: addressId,
        },
      });
      expect(createResponse.statusCode).toBe(200);
      const created = createResponse.json() as {
        order: {
          id: string;
          orderStatus: string;
          paymentMode: string;
          expiresAt: string | null;
          bill: { deliveryFeeMinor: number; subtotalMinor: number };
          actions: string[];
        };
        actions: string[];
      };
      expect(created.order.orderStatus).toBe("PENDING_VENDOR_ACCEPTANCE");
      expect(created.order.expiresAt).toBeTruthy();
      expect(created.order.bill.deliveryFeeMinor).toBeGreaterThan(0);
      expect(created.actions).toContain("await_vendor_acceptance");

      const orderId = created.order.id;

      const upiBeforeAccept = await app.inject({
        method: "POST",
        url: "/v1/payments/direct-upi/instructions",
        headers: { authorization: `Bearer ${token}` },
        payload: { orderId },
      });
      expect(upiBeforeAccept.statusCode).toBe(422);

      const acceptResponse = await app.inject({
        method: "POST",
        url: `/v1/vendors/${shop!.id}/orders/${orderId}/accept`,
        headers: { authorization: `Bearer ${token}` },
      });
      expect(acceptResponse.statusCode).toBe(200);

      const upiAfterAccept = await app.inject({
        method: "POST",
        url: "/v1/payments/direct-upi/instructions",
        headers: { authorization: `Bearer ${token}` },
        payload: { orderId },
      });
      expect(upiAfterAccept.statusCode).toBe(200);
      const upiBody = upiAfterAccept.json() as {
        deepLink: string;
        upiId: string;
        amount: string;
      };
      expect(upiBody.deepLink.startsWith("upi://pay?")).toBe(true);
      expect(upiBody.deepLink).toContain(`pa=${encodeURIComponent(upiBody.upiId)}`);
      expect(upiBody.deepLink).toContain("cu=INR");

      const markPaid = await app.inject({
        method: "POST",
        url: `/v1/orders/${orderId}/payment-confirmations`,
        headers: { authorization: `Bearer ${token}` },
        payload: { role: "customer" },
      });
      expect(markPaid.statusCode).toBe(200);
      expect((markPaid.json() as { status: string }).status).toBe(
        "CUSTOMER_MARKED_PAID",
      );

      const orderAfterPaid = await app.inject({
        method: "GET",
        url: `/v1/orders/${orderId}`,
        headers: { authorization: `Bearer ${token}` },
      });
      expect(orderAfterPaid.statusCode).toBe(200);
      expect(
        (orderAfterPaid.json() as { paymentStatus: string }).paymentStatus,
      ).toBe("CUSTOMER_MARKED_PAID");

      const vendorConfirm = await app.inject({
        method: "POST",
        url: `/v1/orders/${orderId}/payment-confirmations`,
        headers: { authorization: `Bearer ${token}` },
        payload: { role: "vendor", vendorId: shop!.id },
      });
      expect(vendorConfirm.statusCode).toBe(200);
      expect((vendorConfirm.json() as { status: string }).status).toBe(
        "VENDOR_PAYMENT_CONFIRMED",
      );

      const packing = await app.inject({
        method: "POST",
        url: `/v1/vendors/${shop!.id}/orders/${orderId}/status`,
        headers: { authorization: `Bearer ${token}` },
        payload: { toStatus: "PACKING" },
      });
      expect(packing.statusCode).toBe(200);
    },
    60000,
  );

  it("rejects service provider orders", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43211");
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000&vendorKind=SERVICE_PROVIDER`,
    });
    const provider = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Style Studio");
    expect(provider).toBeTruthy();

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: provider!.id,
        fulfillmentType: "SELF_PICKUP",
        paymentMode: "COD",
      },
    });
    expect(createResponse.statusCode).toBe(403);
  });
});
