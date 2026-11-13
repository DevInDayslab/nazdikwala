import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("vendor catalog API", () => {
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

  it("creates and lists vendor products", async () => {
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
        name: "Catalog Test Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);
    const createdVendor = vendorResponse.json() as {
      verificationStatus: string;
      isVerified: boolean;
    };
    expect(createdVendor.verificationStatus).toBe("VERIFIED");
    expect(createdVendor.isVerified).toBe(true);

    const meResponse = await app.inject({
      method: "GET",
      url: "/v1/vendors/me",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(meResponse.statusCode).toBe(200);
    const me = meResponse.json() as {
      verificationStatus: string;
      isVerified: boolean;
    };
    expect(me.verificationStatus).toBe("VERIFIED");
    expect(me.isVerified).toBe(true);

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Test Tea",
        priceMinor: 1500,
        mrpMinor: 1500,
        description: "Strong chai",
        sectionName: "Snacks",
        isAvailable: true,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      id: string;
      name: string;
      priceMinor: number;
      mrpMinor: number;
      isAvailable: boolean;
      requiresPreparation: boolean;
    };
    expect(created.id).toBeTruthy();
    expect(created.name).toBe("Test Tea");
    expect(created.priceMinor).toBe(1500);
    expect(created.mrpMinor).toBe(1500);
    expect(created.isAvailable).toBe(true);
    expect(created.requiresPreparation).toBe(true);

    const overrideResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Chair",
        priceMinor: 500000,
        mrpMinor: 500000,
        sectionName: "Furniture",
        isAvailable: true,
        requiresPreparation: false,
      },
    });
    expect(overrideResponse.statusCode).toBe(200);
    const chair = overrideResponse.json() as { requiresPreparation: boolean };
    expect(chair.requiresPreparation).toBe(false);

    const listResponse = await app.inject({
      method: "GET",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(listResponse.statusCode).toBe(200);
    const listBody = listResponse.json() as {
      data: Array<{
        id: string;
        name: string;
        catalogSectionName?: string | null;
      }>;
      sections: Array<{ id: string; name: string }>;
    };
    const listed = listBody.data.find((product) => product.id === created.id);
    expect(listed).toBeTruthy();
    expect(listed?.catalogSectionName).toBe("Snacks");
    expect(listBody.sections.some((section) => section.name === "Snacks")).toBe(
      true,
    );
  }, 20000);

  it("searches master products and attaches them on create", async () => {
    if (!hasDatabase) return;

    const phone = `98761${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Master Catalog Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });

    const searchResponse = await app.inject({
      method: "GET",
      url: "/v1/master-products/search?q=Amul",
    });
    expect(searchResponse.statusCode).toBe(200);
    const searchBody = searchResponse.json() as {
      data: Array<{ id: string; name: string }>;
    };
    if (searchBody.data.length === 0) return;

    const master = searchBody.data[0]!;
    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: master.name,
        priceMinor: 3000,
        mrpMinor: 3000,
        masterProductId: master.id,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as { masterProductId?: string };
    expect(created.masterProductId).toBe(master.id);
  }, 20000);

  it("creates and deletes vendor catalog sections", async () => {
    if (!hasDatabase) return;

    const phone = `98762${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Section Test Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });

    const createSection = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/catalog-sections",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { name: "Beverages" },
    });
    expect(createSection.statusCode).toBe(200);
    const section = createSection.json() as { id: string; name: string };
    expect(section.id).toBeTruthy();
    expect(section.name).toBe("Beverages");

    const createSnacks = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/catalog-sections",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { name: "Snacks" },
    });
    expect(createSnacks.statusCode).toBe(200);
    const snacks = createSnacks.json() as { id: string; name: string };

    const reorder = await app.inject({
      method: "PUT",
      url: "/v1/vendors/me/catalog-sections/order",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { sectionIds: [snacks.id, section.id] },
    });
    expect(reorder.statusCode).toBe(200);
    const reorderBody = reorder.json() as {
      data: Array<{ id: string; sortOrder: number }>;
    };
    expect(reorderBody.data.map((entry) => entry.id)).toEqual([
      snacks.id,
      section.id,
    ]);

    const createProduct = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Limca",
        priceMinor: 2000,
        mrpMinor: 2000,
        sectionName: "Beverages",
        isAvailable: true,
      },
    });
    expect(createProduct.statusCode).toBe(200);
    const product = createProduct.json() as { id: string };

    const deleteSection = await app.inject({
      method: "DELETE",
      url: `/v1/vendors/me/catalog-sections/${section.id}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(deleteSection.statusCode).toBe(200);

    const listResponse = await app.inject({
      method: "GET",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(listResponse.statusCode).toBe(200);
    const listBody = listResponse.json() as {
      data: Array<{ id: string; catalogSectionName?: string | null }>;
      sections: Array<{ name: string }>;
    };
    expect(listBody.sections.some((entry) => entry.name === "Beverages")).toBe(
      false,
    );
    const listed = listBody.data.find((entry) => entry.id === product.id);
    expect(listed).toBeTruthy();
    expect(listed?.catalogSectionName ?? null).toBeNull();
  }, 20000);
});
