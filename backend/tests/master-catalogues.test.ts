import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import { assertMasterCatalogues } from "../src/db/seed/catalogues/load-catalogues.js";
import { hashPassword } from "../src/utils/password.js";
import type { FastifyInstance } from "fastify";

const expectedMinItems: Record<string, number> = {
  "grocery-kirana": 90,
  "hardware-paints": 55,
  "restaurant-food": 70,
  "cafe-beverages": 25,
  "bakery-sweets": 30,
  "fruits-vegetables": 40,
  "pharmacy-chemist": 25,
  "electronics-mobiles": 25,
};

describe("master catalogues", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const adminEmail = "admin-master-catalogues@nazdikwala.test";
  const adminPassword = "test-admin-password-123";
  const adminPhone = "+919999000081";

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
        name: "Master Catalogues Admin",
      });
      return;
    }
    await app.repos.auth.createUser({
      phone: adminPhone,
      email: adminEmail,
      passwordHash,
      role: "ADMIN",
      name: "Master Catalogues Admin",
    });
  }, 30000);

  afterAll(async () => {
    await app.close();
  }, 15000);

  it("keeps JSON catalogues unique and lodging-free", () => {
    const { catalogs, skuCount } = assertMasterCatalogues();
    const slugs = catalogs.map((catalog) => catalog.categorySlug);
    expect(slugs).not.toContain("hotels-stays");
    expect(slugs).not.toContain("pg-rooms");
    expect(skuCount).toBeGreaterThan(400);

    const placeholdersDir = join(
      dirname(fileURLToPath(import.meta.url)),
      "../static/master-catalog",
    );

    for (const catalog of catalogs) {
      const min = expectedMinItems[catalog.categorySlug] ?? 8;
      expect(catalog.items.length).toBeGreaterThanOrEqual(min);
      for (const item of catalog.items) {
        expect(
          existsSync(join(placeholdersDir, `${item.image}.png`)),
        ).toBe(true);
      }
    }

    const restaurant = catalogs.find(
      (catalog) => catalog.categorySlug === "restaurant-food",
    );
    expect(restaurant?.kind).toBe("dish");
    expect(restaurant?.items.every((item) => typeof item.isVeg === "boolean")).toBe(
      true,
    );
  });

  it("lists master products by categorySlug", async () => {
    if (!hasDatabase || !app.repos) return;

    const sku = `test-ghee-${Date.now()}`;
    await app.repos.masterCatalog.create({
      sku,
      name: "Test Ghee 1L",
      categorySlug: "grocery-kirana",
      section: "Dairy",
      kind: "product",
      suggestedMrp: "620.00",
      quantityLabel: "1 L",
      isActive: true,
    });

    const response = await app.inject({
      method: "GET",
      url: "/v1/master-products?categorySlug=grocery-kirana",
    });
    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      filters: string[];
      data: Array<{ sku: string; name: string; section: string | null }>;
    };
    expect(body.filters).toContain("Dairy");
    expect(body.data.some((item) => item.sku === sku)).toBe(true);

    const search = await app.inject({
      method: "GET",
      url: `/v1/master-products/search?q=Test%20Ghee&categorySlug=grocery-kirana`,
    });
    expect(search.statusCode).toBe(200);
    const searchBody = search.json() as { data: Array<{ sku: string }> };
    expect(searchBody.data.some((item) => item.sku === sku)).toBe(true);
  }, 20000);

  it("lists admin master products for a category in alphabetical order", async () => {
    if (!hasDatabase || !app.repos) return;

    const stamp = Date.now();
    const categorySlug = `admin-sort-${stamp}`;
    await app.repos.masterCatalog.create({
      sku: `aaa-admin-sort-${stamp}`,
      name: "AAA Admin Sort Probe",
      categorySlug,
      section: "Dairy",
      kind: "product",
      suggestedMrp: "10.00",
      isActive: true,
    });
    await app.repos.masterCatalog.create({
      sku: `zzz-admin-sort-${stamp}`,
      name: "ZZZ Admin Sort Probe",
      categorySlug,
      section: "Dairy",
      kind: "product",
      suggestedMrp: "10.00",
      isActive: true,
    });

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: {
        identifier: adminEmail,
        password: adminPassword,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    const { accessToken } = loginResponse.json() as { accessToken: string };

    const response = await app.inject({
      method: "GET",
      url: `/v1/admin/master-products?categorySlug=${categorySlug}&limit=100`,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      data: Array<{ name: string; categorySlug: string | null }>;
    };
    expect(body.data.map((item) => item.name)).toEqual([
      "AAA Admin Sort Probe",
      "ZZZ Admin Sort Probe",
    ]);
  }, 20000);

  it("lets admin create and delete a category and its products", async () => {
    if (!hasDatabase || !app.repos) return;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: {
        identifier: adminEmail,
        password: adminPassword,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    const { accessToken } = loginResponse.json() as { accessToken: string };
    const headers = { authorization: `Bearer ${accessToken}` };
    const stamp = Date.now();
    const name = `Admin Temp Cat ${stamp}`;

    const createdCategory = await app.inject({
      method: "POST",
      url: "/v1/admin/categories",
      headers,
      payload: { name, vendorKind: "SHOP" },
    });
    expect(createdCategory.statusCode).toBe(200);
    const category = createdCategory.json() as { id: string; slug: string };
    expect(category.slug).toBe(`admin-temp-cat-${stamp}`);

    const createdProduct = await app.inject({
      method: "POST",
      url: "/v1/admin/master-products",
      headers,
      payload: {
        name: "Temp Catalogue Item",
        categorySlug: category.slug,
        brand: "Test Brand",
        section: "Test Section",
        suggestedMrpMinor: 12500,
        quantityLabel: "1 pack",
        isVeg: false,
        imageUrl: "/static/master-catalog/box.png",
      },
    });
    expect(createdProduct.statusCode).toBe(200);
    const product = createdProduct.json() as {
      id: string;
      categorySlug: string;
      name: string;
      suggestedMrpMinor: number | null;
      imageUrl: string | null;
    };
    expect(product.categorySlug).toBe(category.slug);
    expect(product.name).toBe("Temp Catalogue Item");
    expect(product.suggestedMrpMinor).toBe(12500);
    expect(product.imageUrl).toBe("/static/master-catalog/box.png");

    const patched = await app.inject({
      method: "PATCH",
      url: `/v1/admin/master-products/${product.id}`,
      headers,
      payload: {
        name: "Temp Catalogue Item Edited",
        suggestedMrpMinor: 19900,
        quantityLabel: "1 pc",
        isVeg: true,
        imageUrl: "/static/master-catalog/box.png",
      },
    });
    expect(patched.statusCode).toBe(200);
    const patchedBody = patched.json() as {
      name: string;
      suggestedMrpMinor: number | null;
      quantityLabel: string | null;
      isVeg: boolean | null;
      imageUrl: string | null;
    };
    expect(patchedBody.name).toBe("Temp Catalogue Item Edited");
    expect(patchedBody.suggestedMrpMinor).toBe(19900);
    expect(patchedBody.quantityLabel).toBe("1 pc");
    expect(patchedBody.isVeg).toBe(true);
    expect(patchedBody.imageUrl).toBe("/static/master-catalog/box.png");

    const patchedCategory = await app.inject({
      method: "PATCH",
      url: `/v1/admin/categories/${category.id}`,
      headers,
      payload: { name: `${name} Edited`, isActive: true },
    });
    expect(patchedCategory.statusCode).toBe(200);
    expect((patchedCategory.json() as { name: string }).name).toBe(
      `${name} Edited`,
    );

    const listed = await app.inject({
      method: "GET",
      url: `/v1/admin/master-products?categorySlug=${category.slug}&limit=100`,
      headers,
    });
    expect(listed.statusCode).toBe(200);
    const listedBody = listed.json() as { data: Array<{ id: string }> };
    expect(listedBody.data.some((item) => item.id === product.id)).toBe(true);

    const deletedProduct = await app.inject({
      method: "DELETE",
      url: `/v1/admin/master-products/${product.id}`,
      headers,
    });
    expect(deletedProduct.statusCode).toBe(200);

    const deletedCategory = await app.inject({
      method: "DELETE",
      url: `/v1/admin/categories/${category.id}`,
      headers,
    });
    expect(deletedCategory.statusCode).toBe(200);
  }, 20000);

  it("deletes the previous unused media when a master product photo is replaced", async () => {
    if (!hasDatabase || !app.repos) return;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: { identifier: adminEmail, password: adminPassword },
    });
    expect(loginResponse.statusCode).toBe(200);
    const { accessToken } = loginResponse.json() as { accessToken: string };
    const headers = { authorization: `Bearer ${accessToken}` };
    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);

    async function uploadPhoto() {
      const intentResponse = await app.inject({
        method: "POST",
        url: "/v1/media/upload-intents",
        headers,
        payload: {
          purpose: "product_image",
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
          ...headers,
          "content-type": "image/jpeg",
        },
        payload: jpeg,
      });
      expect(uploadResponse.statusCode).toBe(200);
      const uploaded = uploadResponse.json() as { url?: string };
      return {
        assetId: intent.assetId,
        url: uploaded.url ?? `/v1/media/${intent.assetId}/content`,
      };
    }

    const first = await uploadPhoto();
    const stamp = Date.now();
    const createdCategory = await app.inject({
      method: "POST",
      url: "/v1/admin/categories",
      headers,
      payload: { name: `Admin Photo Cat ${stamp}`, vendorKind: "SHOP" },
    });
    expect(createdCategory.statusCode).toBe(200);
    const category = createdCategory.json() as { id: string; slug: string };

    const createdProduct = await app.inject({
      method: "POST",
      url: "/v1/admin/master-products",
      headers,
      payload: {
        name: "Photo Replace Item",
        categorySlug: category.slug,
        imageUrl: first.url,
      },
    });
    expect(createdProduct.statusCode).toBe(200);
    const product = createdProduct.json() as { id: string };

    const stillUsed = await app.inject({
      method: "DELETE",
      url: `/v1/media/${first.assetId}`,
      headers,
    });
    expect(stillUsed.statusCode).toBe(409);

    const second = await uploadPhoto();
    const patched = await app.inject({
      method: "PATCH",
      url: `/v1/admin/master-products/${product.id}`,
      headers,
      payload: { imageUrl: second.url },
    });
    expect(patched.statusCode).toBe(200);

    const oldGone = await app.inject({
      method: "GET",
      url: `/v1/media/${first.assetId}/content`,
    });
    expect(oldGone.statusCode).toBe(404);
    const newKept = await app.inject({
      method: "GET",
      url: `/v1/media/${second.assetId}/content`,
    });
    expect(newKept.statusCode).toBe(200);

    await app.inject({
      method: "DELETE",
      url: `/v1/admin/master-products/${product.id}`,
      headers,
    });
    await app.inject({
      method: "DELETE",
      url: `/v1/admin/categories/${category.id}`,
      headers,
    });
  }, 30000);

  it("puts custom products live with needsReview and leaves them live after review", async () => {
    if (!hasDatabase) return;

    const phone = `98767${Date.now().toString().slice(-5)}`;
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
        name: "Custom Listing Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);
    const vendor = vendorResponse.json() as { id: string };

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "House Mix Namkeen",
        priceMinor: 4000,
        mrpMinor: 4500,
        sectionName: "Snacks",
        isAvailable: true,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      id: string;
      needsReview: boolean;
      isAvailable: boolean;
      masterProductId: string | null;
    };
    expect(created.needsReview).toBe(true);
    expect(created.isAvailable).toBe(true);
    expect(created.masterProductId).toBeNull();

    const publicList = await app.inject({
      method: "GET",
      url: `/v1/vendors/${vendor.id}/products`,
    });
    expect(publicList.statusCode).toBe(200);
    const publicBody = publicList.json() as {
      data: Array<{ id: string }>;
    };
    expect(publicBody.data.some((item) => item.id === created.id)).toBe(true);

    const adminLogin = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: { identifier: adminEmail, password: adminPassword },
    });
    expect(adminLogin.statusCode).toBe(200);
    const { accessToken: adminToken } = adminLogin.json() as {
      accessToken: string;
    };

    const listings = await app.inject({
      method: "GET",
      url: "/v1/admin/custom-listings?kind=product",
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(listings.statusCode).toBe(200);
    const listingBody = listings.json() as {
      data: Array<{ id: string; name: string }>;
    };
    expect(listingBody.data.some((item) => item.id === created.id)).toBe(true);

    const review = await app.inject({
      method: "POST",
      url: `/v1/admin/custom-listings/${created.id}/review`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { action: "clear", kind: "product" },
    });
    expect(review.statusCode).toBe(200);

    const stillPublic = await app.inject({
      method: "GET",
      url: `/v1/vendors/${vendor.id}/products`,
    });
    const stillPublicBody = stillPublic.json() as {
      data: Array<{ id: string }>;
    };
    expect(stillPublicBody.data.some((item) => item.id === created.id)).toBe(
      true,
    );
  }, 30000);

  it("enhances an owned upload without a vendor row", async () => {
    if (!hasDatabase) return;
    if (process.env.GEMINI_API_KEY?.trim()) return;

    const phone = `98768${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
    const intentResponse = await app.inject({
      method: "POST",
      url: "/v1/media/upload-intents",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        purpose: "product_image",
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

    const enhanceResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/media/enhance",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { assetId: intent.assetId, kind: "dish" },
    });
    expect(enhanceResponse.statusCode).toBe(422);
    const body = enhanceResponse.json() as { message?: string };
    expect(body.message).toContain("GEMINI_API_KEY");
  }, 30000);
});
