import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("ads monetization API", () => {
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

  async function createVendorWithProduct() {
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
        name: `Ads Shop ${Date.now()}`,
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);

    const productName = `Promoted Tea ${Date.now()}`;
    const productResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: productName,
        priceMinor: 2000,
        mrpMinor: 2500,
        isAvailable: true,
      },
    });
    expect(productResponse.statusCode).toBe(200);
    const product = productResponse.json() as { id: string };

    return { accessToken, productId: product.id, productName };
  }

  it("creates vendor campaign and isolates vendor access", async () => {
    if (!hasDatabase) return;

    const vendorA = await createVendorWithProduct();
    const vendorB = await createVendorWithProduct();

    const startsAt = new Date(Date.now() - 60_000).toISOString();
    const endsAt = new Date(Date.now() + 86_400_000).toISOString();

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendorA.accessToken}` },
      payload: {
        name: "Vendor Promo",
        adType: "SPONSORED_VENDOR",
        budgetMinor: 10_000,
        dailyBudgetMinor: 5_000,
        bidAmountMinor: 500,
        startsAt,
        endsAt,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as { id: string; status: string };
    expect(created.id).toBeTruthy();
    expect(created.status).toBe("ACTIVE");

    const foreignGet = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${created.id}`,
      headers: { authorization: `Bearer ${vendorB.accessToken}` },
    });
    expect(foreignGet.statusCode).toBe(404);
  }, 30_000);

  it("tracks impressions, clicks, CPC spend, and exhausts budget", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const startsAt = new Date(Date.now() - 60_000).toISOString();
    const endsAt = new Date(Date.now() + 86_400_000).toISOString();

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Low Budget Promo",
        adType: "SPONSORED_PRODUCT",
        productId: vendor.productId,
        budgetMinor: 1_000,
        bidAmountMinor: 500,
        startsAt,
        endsAt,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const { id: campaignId } = createResponse.json() as { id: string };

    const detail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const campaign = detail.json() as { ad: { id: string } };
    const adId = campaign.ad.id;

    const homePlacements = await app.inject({
      method: "GET",
      url: `/v1/ads/placements/search?query=${encodeURIComponent(vendor.productName)}&lat=23.2599&lng=77.4126`,
    });
    expect(homePlacements.statusCode).toBe(200);
    const placements = homePlacements.json() as {
      data: Array<{ id: string; isSponsored: boolean }>;
    };
    expect(placements.data.some((item) => item.id === adId)).toBe(true);

    const impression = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/impression`,
    });
    expect(impression.statusCode).toBe(200);

    const click = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/click`,
    });
    expect(click.statusCode).toBe(200);

    const analyticsAfterClick = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}/analytics`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const analytics = analyticsAfterClick.json() as {
      impressions: number;
      clicks: number;
      spentMinor: number;
      remainingBudgetMinor: number;
    };
    expect(analytics.impressions).toBeGreaterThanOrEqual(1);
    expect(analytics.clicks).toBe(1);
    expect(analytics.spentMinor).toBe(500);
    expect(analytics.remainingBudgetMinor).toBe(500);

    await Bun.sleep(5100);
    const secondClick = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/click`,
    });
    expect(secondClick.statusCode).toBe(200);

    const analyticsExhausted = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}/analytics`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const exhausted = analyticsExhausted.json() as {
      spentMinor: number;
      remainingBudgetMinor: number;
    };
    expect(exhausted.spentMinor).toBe(1_000);
    expect(exhausted.remainingBudgetMinor).toBe(0);

    const completed = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(completed.statusCode).toBe(200);
    expect((completed.json() as { status: string }).status).toBe("COMPLETED");

    const pauseResponse = await app.inject({
      method: "POST",
      url: `/v1/ads/campaigns/${campaignId}/pause`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(pauseResponse.statusCode).toBe(422);

    const resumeResponse = await app.inject({
      method: "POST",
      url: `/v1/ads/campaigns/${campaignId}/resume`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(resumeResponse.statusCode).toBe(422);
  }, 90_000);
});
