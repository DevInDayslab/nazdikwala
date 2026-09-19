import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import type { FastifyInstance } from "fastify";

import { buildApp } from "../src/app.js";

describe("media content access", () => {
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

  it("lets anyone read an uploaded product image", async () => {
    if (!hasDatabase || !app.services) return;

    const phone = `98765${Date.now().toString().slice(-5)}`;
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
    const uploaded = uploadResponse.json() as { url: string };
    expect(uploaded.url).toBe(`/v1/media/${intent.assetId}/content`);

    const publicResponse = await app.inject({
      method: "GET",
      url: `/v1/media/${intent.assetId}/content`,
    });
    expect(publicResponse.statusCode).toBe(200);
    expect(publicResponse.headers["content-type"]).toContain("image/jpeg");
    expect(Buffer.from(publicResponse.rawPayload).equals(jpeg)).toBe(true);

    const stored = await app.repos?.media.findById(intent.assetId);
    const storageName = stored?.storageKey
      .split("/")
      .pop()
      ?.replace(/\.[^.]+$/, "");
    if (storageName && storageName !== intent.assetId) {
      const byFilename = await app.inject({
        method: "GET",
        url: `/v1/media/${storageName}/content`,
      });
      expect(byFilename.statusCode).toBe(200);
    }
  }, 30000);

  it("keeps payment screenshots private", async () => {
    if (!hasDatabase || !app.services) return;

    const phone = `98764${Date.now().toString().slice(-5)}`;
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
        purpose: "payment_screenshot",
        contentType: "image/jpeg",
        byteSize: jpeg.byteLength,
      },
    });
    expect(intentResponse.statusCode).toBe(200);
    const intent = intentResponse.json() as { assetId: string; uploadUrl: string };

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

    const publicResponse = await app.inject({
      method: "GET",
      url: `/v1/media/${intent.assetId}/content`,
    });
    expect(publicResponse.statusCode).toBe(403);
  }, 30000);

  it("lets anyone read an uploaded UPI QR", async () => {
    if (!hasDatabase || !app.services) return;

    const phone = `98762${Date.now().toString().slice(-5)}`;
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
        purpose: "upi_qr",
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

    const publicResponse = await app.inject({
      method: "GET",
      url: `/v1/media/${intent.assetId}/content`,
    });
    expect(publicResponse.statusCode).toBe(200);
    expect(publicResponse.headers["content-type"]).toContain("image/jpeg");
  }, 30000);

  it("rejects enhance when GEMINI_API_KEY is unset", async () => {
    if (!hasDatabase || !app.services) return;
    if (process.env.GEMINI_API_KEY?.trim()) return;

    const phone = `98763${Date.now().toString().slice(-5)}`;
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
        name: "Enhance Test Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);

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
    const intent = intentResponse.json() as { assetId: string; uploadUrl: string };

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
      payload: { assetId: intent.assetId },
    });
    expect(enhanceResponse.statusCode).toBe(422);
    const body = enhanceResponse.json() as { message?: string };
    expect(body.message).toContain("GEMINI_API_KEY");
  }, 30000);

  it("lets the owner delete an unused uploaded image", async () => {
    if (!hasDatabase || !app.services) return;

    const phone = `98761${Date.now().toString().slice(-5)}`;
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

    const deleted = await app.inject({
      method: "DELETE",
      url: `/v1/media/${intent.assetId}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(deleted.statusCode).toBe(200);

    const missing = await app.inject({
      method: "GET",
      url: `/v1/media/${intent.assetId}/content`,
    });
    expect(missing.statusCode).toBe(404);
  }, 30000);
});
