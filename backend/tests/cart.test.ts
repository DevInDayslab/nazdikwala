import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("multi-vendor cart", () => {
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
          message: `9198765${phoneSuffix}`,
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
    globalThis.fetch = originalFetch;
    return body.accessToken;
  }

  async function shopProduct(shopName: string) {
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === shopName);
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
    return { shopId: shop!.id, productId: product!.id };
  }

  it("keeps the other shop in the cart after checking out one vendor", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43901");
    const shopA = await shopProduct("Punjabi Dhaba");
    const shopB = await shopProduct("Smart Bazaar");
    expect(shopA.shopId).not.toBe(shopB.shopId);

    const putA = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shopA.shopId,
        items: [{ productId: shopA.productId, quantity: 1 }],
      },
    });
    expect(putA.statusCode).toBe(200);

    const putB = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shopB.shopId,
        items: [{ productId: shopB.productId, quantity: 2 }],
      },
    });
    expect(putB.statusCode).toBe(200);

    const merged = await app.inject({
      method: "GET",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(merged.statusCode).toBe(200);
    const before = merged.json() as {
      itemCount: number;
      items: Array<{ sellerId: string; productId: string }>;
    };
    expect(before.itemCount).toBe(3);
    expect(new Set(before.items.map((item) => item.sellerId))).toEqual(
      new Set([shopA.shopId, shopB.shopId]),
    );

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
        "idempotency-key": `multi-cart-${Date.now()}`,
      },
      payload: {
        vendorId: shopA.shopId,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "COD",
        customerAddressId: addressId,
      },
    });
    expect(createResponse.statusCode).toBe(200);

    const after = await app.inject({
      method: "GET",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(after.statusCode).toBe(200);
    const remaining = after.json() as {
      itemCount: number;
      items: Array<{ sellerId: string; productId: string; quantity: number }>;
    };
    expect(remaining.itemCount).toBe(2);
    expect(remaining.items).toHaveLength(1);
    expect(remaining.items[0]?.sellerId).toBe(shopB.shopId);
    expect(remaining.items[0]?.productId).toBe(shopB.productId);
    expect(remaining.items[0]?.quantity).toBe(2);
  }, 60000);
});
