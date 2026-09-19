import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("v1 API", () => {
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
        vendors.find((vendor) => vendor.name === "Smart Bazaar") ?? vendors[0];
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

  it("returns categories when database is configured", async () => {
    if (!hasDatabase) {
      expect(app.services).toBeUndefined();
      return;
    }

    const response = await app.inject({
      method: "GET",
      url: "/v1/categories",
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { data: unknown[] };
    expect(Array.isArray(body.data)).toBe(true);
  });

  it("returns verified nearby vendors for discovery", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000&limit=100`,
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      vendors: Array<{ id: string; name: string }>;
      sponsored: unknown[];
    };
    expect(Array.isArray(body.vendors)).toBe(true);
    expect(body.vendors.length).toBeGreaterThan(0);
    expect(body.vendors.every((vendor) => vendor.id && vendor.name)).toBe(true);
    expect(
      body.vendors.some((vendor) => vendor.name === "Pending Grocery"),
    ).toBe(false);
  });

  it("returns product and vendor hits for typed discovery search", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&query=Maggi&limit=20`,
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      vendors: Array<{ id: string; name: string }>;
      products: Array<{
        product: { id: string; name: string };
        vendor: { id: string; name: string };
      }>;
    };
    expect(body.products.some((hit) => /maggi/i.test(hit.product.name))).toBe(
      true,
    );
    expect(body.vendors.length).toBeGreaterThan(0);
  });

  it("returns nearby trending search tags", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "GET",
      url: `/v1/discovery/trending?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=50000`,
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      tags: Array<{ label: string; query: string }>;
    };
    expect(Array.isArray(body.tags)).toBe(true);
  });

  it("defaults missing discovery lng instead of rejecting NaN", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}`,
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { vendors: unknown[] };
    expect(Array.isArray(body.vendors)).toBe(true);
  });

  it("rejects discovery when lng is not a finite number", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=not-a-number`,
    });

    expect(response.statusCode).toBe(400);
    const body = response.json() as { message: string };
    expect(body.message).not.toContain("NaN");
    expect(body.message.toLowerCase()).toContain("lng");
  });

  it("caps bbox discovery candidates when a limit is provided", async () => {
    if (!hasDatabase || !app.repos) return;

    const uncapped = await app.repos.vendor.discoverCandidates({
      minLat: -90,
      maxLat: 90,
      minLng: -180,
      maxLng: 180,
    });
    const capped = await app.repos.vendor.discoverCandidates({
      minLat: -90,
      maxLat: 90,
      minLng: -180,
      maxLng: 180,
      lat: discoveryLat,
      lng: discoveryLng,
      limit: 5,
    });

    expect(capped.length).toBeLessThanOrEqual(5);
    if (uncapped.length > 5) {
      expect(capped.length).toBe(5);
    }
  });

  it("allows backend OTP request in local mode for an eligible customer phone", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/request",
      payload: { phone: "+919876543210" },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { success: boolean };
    expect(body.success).toBe(true);
  });

  it("authenticates with MSG91 login flow for a new customer", async () => {
    if (!hasDatabase) return;

    globalThis.fetch = ((async () =>
      new Response(JSON.stringify({ type: "success", mobile: "9876543210" }), {
        status: 200,
        headers: { "content-type": "application/json" },
      })) as unknown) as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: { access_token: "dummy.msg91.token", phone: "9876543210" },
    });

    expect(loginResponse.statusCode).toBe(200);
    const body = loginResponse.json() as {
      accessToken: string;
      user: { phone: string };
    };
    expect(body.accessToken).toBeTruthy();
    expect(body.user.phone).toBe("+919876543210");

    const meResponse = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${body.accessToken}` },
    });

    expect(meResponse.statusCode).toBe(200);
  });

  it("authenticates vendor with dev OTP", async () => {
    if (!hasDatabase) return;

    const phone = "9876543299";
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });

    expect(verifyResponse.statusCode).toBe(200);
    const body = verifyResponse.json() as {
      accessToken: string;
      user: { phone: string; role: string };
    };
    expect(body.accessToken).toBeTruthy();
    expect(body.user.phone).toBe(`+91${phone}`);
    expect(body.user.role).toBe("VENDOR");
  });

  it("rejects login with invalid MSG91 token", async () => {
    if (!hasDatabase) return;

    globalThis.fetch = ((async () =>
      new Response(JSON.stringify({ type: "error", message: "Invalid token" }), {
        status: 401,
        headers: { "content-type": "application/json" },
      })) as unknown) as typeof fetch;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: { access_token: "bad-token", phone: "9876543210" },
    });

    expect(response.statusCode).toBe(401);
  });

  it("updates customer profile with PATCH /v1/me", async () => {
    if (!hasDatabase) return;

    globalThis.fetch = ((async () =>
      new Response(JSON.stringify({ type: "success", mobile: "9876543211" }), {
        status: 200,
        headers: { "content-type": "application/json" },
      })) as unknown) as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: { access_token: "dummy.msg91.token", phone: "9876543211" },
    });

    expect(loginResponse.statusCode).toBe(200);
    const loginBody = loginResponse.json() as { accessToken: string };

    const updateResponse = await app.inject({
      method: "PATCH",
      url: "/v1/me",
      headers: { authorization: `Bearer ${loginBody.accessToken}` },
      payload: {
        name: "Updated Name",
        email: "updated@example.com",
        gender: "Male",
        dateOfBirth: "1998-04-12T00:00:00.000Z",
      },
    });

    expect(updateResponse.statusCode).toBe(200);
    const updated = updateResponse.json() as {
      name: string;
      email: string;
      gender: string;
    };
    expect(updated.name).toBe("Updated Name");
    expect(updated.email).toBe("updated@example.com");
    expect(updated.gender).toBe("Male");
  });

  it(
    "returns 409 when PATCH /v1/me uses another account's email",
    async () => {
    if (!hasDatabase) return;

    const suffix = Date.now().toString().slice(-6);
    const ownerLogin = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: {
        phone: `98120${suffix.slice(0, 5)}`,
        otp: "123456",
        name: "Email Owner",
      },
    });
    expect(ownerLogin.statusCode).toBe(200);
    const ownerToken = (ownerLogin.json() as { accessToken: string }).accessToken;
    const takenEmail = `taken-${suffix}@example.com`;
    const ownerUpdate = await app.inject({
      method: "PATCH",
      url: "/v1/me",
      headers: { authorization: `Bearer ${ownerToken}` },
      payload: { email: takenEmail },
    });
    expect(ownerUpdate.statusCode).toBe(200);

    const otherLogin = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: {
        phone: `98121${suffix.slice(0, 5)}`,
        otp: "123456",
        name: "Email Other",
      },
    });
    expect(otherLogin.statusCode).toBe(200);
    const otherToken = (otherLogin.json() as { accessToken: string }).accessToken;
    const conflictResponse = await app.inject({
      method: "PATCH",
      url: "/v1/me",
      headers: { authorization: `Bearer ${otherToken}` },
      payload: {
        name: "Email Other",
        email: takenEmail,
        gender: "Male",
        dateOfBirth: "2004-01-24T00:00:00.000Z",
      },
    });
    expect(conflictResponse.statusCode).toBe(409);
    expect(conflictResponse.json()).toMatchObject({
      message: "This email is already in use",
    });
    },
    30000,
  );

  it(
    "keeps an existing Google profile photo on PATCH /v1/me",
    async () => {
    if (!hasDatabase || !app.repos) return;

    const phone = `98122${Date.now().toString().slice(-5)}`;
    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone, otp: "123456", name: "Google Photo" },
    });
    expect(loginResponse.statusCode).toBe(200);
    const { accessToken, user } = loginResponse.json() as {
      accessToken: string;
      user: { id: string };
    };
    const googleUrl =
      "https://lh3.googleusercontent.com/a/ACg8oc-profile-keep-test=s96-c";
    await app.repos.user.updateProfile(user.id, { profileImageUrl: googleUrl });

    const updateResponse = await app.inject({
      method: "PATCH",
      url: "/v1/me",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Google Photo",
        email: `google-photo-${phone}@example.com`,
        gender: "Male",
        dateOfBirth: "2004-01-24T00:00:00.000Z",
        profileImageUrl: googleUrl,
      },
    });
    expect(updateResponse.statusCode).toBe(200);
    expect(updateResponse.json()).toMatchObject({
      profileImageUrl: googleUrl,
      gender: "Male",
    });
    },
    30000,
  );

  it(
    "saves an uploaded customer profile photo on PATCH /v1/me",
    async () => {
    if (!hasDatabase) return;

    const phone = `98111${Date.now().toString().slice(-5)}`;
    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone, otp: "123456", name: "Photo Customer" },
    });
    expect(loginResponse.statusCode).toBe(200);
    const { accessToken } = loginResponse.json() as { accessToken: string };

    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
    const intentResponse = await app.inject({
      method: "POST",
      url: "/v1/media/upload-intents",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        purpose: "profile_image",
        contentType: "image/jpeg",
        byteSize: jpeg.byteLength,
      },
    });
    expect(intentResponse.statusCode).toBe(200);
    const intent = intentResponse.json() as {
      assetId: string;
      uploadUrl: string;
    };

    const uploadResponse = await app.inject({
      method: "PUT",
      url: intent.uploadUrl,
      headers: {
        authorization: `Bearer ${accessToken}`,
        "content-type": "image/jpeg",
      },
      payload: jpeg,
    });
    expect(uploadResponse.statusCode).toBe(200);
    const uploaded = uploadResponse.json() as { url: string };

    const updateResponse = await app.inject({
      method: "PATCH",
      url: "/v1/me",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { profileImageUrl: uploaded.url },
    });
    expect(updateResponse.statusCode).toBe(200);
    const updated = updateResponse.json() as { profileImageUrl: string | null };
    expect(updated.profileImageUrl).toBe(`/v1/media/${intent.assetId}/content`);

    const rejected = await app.inject({
      method: "PATCH",
      url: "/v1/me",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { profileImageUrl: "https://example.com/not-ours.jpg" },
    });
    expect(rejected.statusCode).toBe(400);
    },
    30000,
  );

  it("returns unauthorized for /v1/me without token", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "GET",
      url: "/v1/me",
    });

    expect(response.statusCode).toBe(401);
  });

  it(
    "returns storefront, catalogue, and services for verified vendors",
    async () => {
    if (!hasDatabase) return;

    const shopDiscoveryResponse = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000&limit=20&vendorKind=SHOP`,
    });
    expect(shopDiscoveryResponse.statusCode).toBe(200);
    const shopDiscovery = shopDiscoveryResponse.json() as {
      vendors: Array<{ id: string; name: string; vendorKind?: string }>;
    };

    const serviceDiscoveryResponse = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000&limit=20&vendorKind=SERVICE_PROVIDER`,
    });
    expect(serviceDiscoveryResponse.statusCode).toBe(200);
    const serviceDiscovery = serviceDiscoveryResponse.json() as {
      vendors: Array<{ id: string; name: string; vendorKind?: string }>;
    };

    const shop = shopDiscovery.vendors.find(
      (vendor) => vendor.name === "Smart Bazaar",
    );
    const serviceProvider = serviceDiscovery.vendors.find(
      (vendor) => vendor.name === "Style Studio",
    );
    expect(shop).toBeTruthy();
    expect(serviceProvider).toBeTruthy();

    const storefrontResponse = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/storefront?lat=${discoveryLat}&lng=${discoveryLng}`,
    });
    expect(storefrontResponse.statusCode).toBe(200);
    const storefront = storefrontResponse.json() as {
      vendorKind: string;
      sections: unknown[];
      vendor: { name: string; isVerified: boolean };
    };
    expect(storefront.vendorKind).toBe("SHOP");
    expect(storefront.vendor.isVerified).toBe(true);
    expect(storefront.sections.length).toBeGreaterThan(0);

    const catalogueResponse = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    expect(catalogueResponse.statusCode).toBe(200);
    const catalogue = catalogueResponse.json() as {
      products: Array<{ id: string; priceMinor: number; mrpMinor: number }>;
      total: number;
    };
    expect(catalogue.total).toBeGreaterThan(0);
    expect(catalogue.products[0]?.priceMinor).toBeGreaterThan(0);

    const previewResponse = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/products?limit=1`,
    });
    expect(previewResponse.statusCode).toBe(200);
    const preview = previewResponse.json() as { data: unknown[] };
    expect(preview.data.length).toBeLessThanOrEqual(1);

    const allProductsResponse = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/products`,
    });
    expect(allProductsResponse.statusCode).toBe(200);
    const allProducts = allProductsResponse.json() as { data: unknown[] };
    if (allProducts.data.length > 1) {
      expect(preview.data.length).toBe(1);
    }

    const servicesDenied = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/services`,
    });
    expect(servicesDenied.statusCode).toBe(403);

    const servicesResponse = await app.inject({
      method: "GET",
      url: `/v1/vendors/${serviceProvider!.id}/services`,
    });
    expect(servicesResponse.statusCode).toBe(200);
    const services = servicesResponse.json() as {
      services: Array<{ id: string; name: string; priceMinor: number }>;
      total: number;
    };
    expect(services.total).toBeGreaterThan(0);

    const catalogueDenied = await app.inject({
      method: "GET",
      url: `/v1/vendors/${serviceProvider!.id}/catalogue`,
    });
    expect(catalogueDenied.statusCode).toBe(403);

    const productId = catalogue.products[0]!.id;
    const productResponse = await app.inject({
      method: "GET",
      url: `/v1/products/${productId}`,
    });
    expect(productResponse.statusCode).toBe(200);
    const product = productResponse.json() as {
      id: string;
      vendorId: string;
      priceMinor: number;
      mrpMinor: number;
      isAvailable: boolean;
    };
    expect(product.vendorId).toBe(shop!.id);
    expect(product.mrpMinor).toBeGreaterThanOrEqual(product.priceMinor);

    const sectionId = (
      storefrontResponse.json() as { sections: Array<{ id: string }> }
    ).sections[0]!.id;
    const sectionCatalogueResponse = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue?sectionId=${sectionId}`,
    });
    expect(sectionCatalogueResponse.statusCode).toBe(200);
    const sectionCatalogue = sectionCatalogueResponse.json() as {
      sections: Array<{ id: string; products: unknown[] }>;
      total: number;
    };
    expect(sectionCatalogue.sections).toHaveLength(1);
    expect(sectionCatalogue.sections[0]!.id).toBe(sectionId);
    expect(sectionCatalogue.total).toBeGreaterThan(0);
    },
    20000,
  );
});
