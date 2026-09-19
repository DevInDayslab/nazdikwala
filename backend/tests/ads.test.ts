import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { createHmac } from "node:crypto";
import { sql } from "drizzle-orm";

import { buildApp } from "../src/app.js";
import { hashPassword } from "../src/utils/password.js";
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
    if (hasDatabase && app.db) {
      try {
        await app.db.execute(
          sql`ALTER TYPE "wallet_type" ADD VALUE IF NOT EXISTS 'AD'`,
        );
      } catch {
        // ponytail: some Postgres versions refuse ADD VALUE in a transaction; migrate 0012 covers this.
      }
      for (const stmt of [
        sql`ALTER TYPE "ad_campaign_status" ADD VALUE IF NOT EXISTS 'REJECTED'`,
        sql`ALTER TYPE "ad_type" ADD VALUE IF NOT EXISTS 'CATEGORY_BOOST'`,
        sql`ALTER TYPE "ad_type" ADD VALUE IF NOT EXISTS 'JOB_BOOST'`,
        sql`ALTER TABLE "ads" ADD COLUMN IF NOT EXISTS "category_id" uuid`,
        sql`ALTER TABLE "ads" ADD COLUMN IF NOT EXISTS "job_id" uuid`,
        sql`ALTER TABLE "ad_events" ADD COLUMN IF NOT EXISTS "placement" varchar(32)`,
        sql`ALTER TABLE "ad_events" ADD COLUMN IF NOT EXISTS "clearing_price_minor" integer`,
      ]) {
        try {
          await app.db.execute(stmt);
        } catch {
          // already present
        }
      }
    }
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

  async function fundAdWallet(accessToken: string, amountMinor = 10_000) {
    const topUp = await app.inject({
      method: "POST",
      url: "/v1/ads/wallet/top-ups",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { amountMinor },
    });
    expect(topUp.statusCode).toBe(200);
    const session = topUp.json() as {
      captured: boolean;
      razorpayOrderId: string;
    };
    if (!session.captured) {
      const secret = process.env.RAZORPAY_KEY_SECRET ?? "";
      const verify = await app.inject({
        method: "POST",
        url: "/v1/ads/wallet/top-ups/verify",
        headers: { authorization: `Bearer ${accessToken}` },
        payload: {
          razorpayOrderId: session.razorpayOrderId,
          razorpayPaymentId: "pay_test",
          razorpaySignature: secret
            ? createHmac("sha256", secret)
                .update(`${session.razorpayOrderId}|pay_test`)
                .digest("hex")
            : "sig_test",
        },
      });
      expect(verify.statusCode).toBe(200);
    }
    return session;
  }

  async function adminToken() {
    const email = "ads-review-admin@nazdikwala.test";
    const password = "test-admin-password-123";
    const passwordHash = await hashPassword(password);
    await app.repos!.auth.upsertAdminUser({
      email,
      passwordHash,
      phone: "+919999000188",
      name: "Ads Admin",
    });
    const login = await app.inject({
      method: "POST",
      url: "/v1/admin/auth/login",
      payload: { identifier: email, password },
    });
    expect(login.statusCode).toBe(200);
    return (login.json() as { accessToken: string }).accessToken;
  }

  async function reviewCampaign(
    campaignId: string,
    action: "APPROVE" | "REJECT",
  ) {
    const token = await adminToken();
    const review = await app.inject({
      method: "POST",
      url: `/v1/admin/ad-campaigns/${campaignId}/review`,
      headers: { authorization: `Bearer ${token}` },
      payload: { action },
    });
    expect(review.statusCode).toBe(200);
  }

  async function approveCampaign(campaignId: string) {
    await reviewCampaign(campaignId, "APPROVE");
  }

  function campaignWindow() {
    return {
      startsAt: new Date(Date.now() - 60_000).toISOString(),
      endsAt: new Date(Date.now() + 86_400_000).toISOString(),
    };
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
    expect(created.status).toBe("PENDING");

    const foreignGet = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${created.id}`,
      headers: { authorization: `Bearer ${vendorB.accessToken}` },
    });
    expect(foreignGet.statusCode).toBe(404);
  }, 30_000);

  it("snapshots shop banner or a custom poster as ad creative", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const coverUrl = "https://cdn.example.com/shop-banner.jpg";
    const patch = await app.inject({
      method: "PATCH",
      url: "/v1/vendors/me",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: { coverImageUrl: coverUrl },
    });
    expect(patch.statusCode).toBe(200);

    const startsAt = new Date(Date.now() - 60_000).toISOString();
    const endsAt = new Date(Date.now() + 86_400_000).toISOString();

    const shopCampaign = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Shop Banner Promo",
        adType: "SPONSORED_VENDOR",
        budgetMinor: 10_000,
        bidAmountMinor: 500,
        startsAt,
        endsAt,
      },
    });
    expect(shopCampaign.statusCode).toBe(200);
    const shopId = (shopCampaign.json() as { id: string }).id;
    const shopDetail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${shopId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(
      (shopDetail.json() as { ad: { imageUrl: string | null } }).ad.imageUrl,
    ).toBe(coverUrl);

    const posterUrl = "/v1/media/2f5b745a-0db6-4708-93e3-af54d6635418/content";
    const posterCampaign = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Custom Poster Promo",
        adType: "SPONSORED_VENDOR",
        imageUrl: posterUrl,
        budgetMinor: 10_000,
        bidAmountMinor: 500,
        startsAt,
        endsAt,
      },
    });
    expect(posterCampaign.statusCode).toBe(200);
    const posterId = (posterCampaign.json() as { id: string }).id;
    const posterDetail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${posterId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(
      (posterDetail.json() as { ad: { imageUrl: string | null } }).ad.imageUrl,
    ).toBe(posterUrl);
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
        budgetMinor: 200,
        bidAmountMinor: 200,
        startsAt,
        endsAt,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const { id: campaignId } = createResponse.json() as { id: string };
    await approveCampaign(campaignId);

    await fundAdWallet(vendor.accessToken, 10_000);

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
    expect(analytics.spentMinor).toBe(100);
    expect(analytics.remainingBudgetMinor).toBe(100);

    await new Promise((resolve) => setTimeout(resolve, 5100));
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
    expect(exhausted.spentMinor).toBe(200);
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

  it("fetches ad wallet balance, tops up, and lists transactions", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const empty = await app.inject({
      method: "GET",
      url: "/v1/ads/wallet",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(empty.statusCode).toBe(200);
    expect((empty.json() as { balanceMinor: number }).balanceMinor).toBe(0);

    const session = await fundAdWallet(vendor.accessToken, 10_000);

    const funded = await app.inject({
      method: "GET",
      url: "/v1/ads/wallet",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect((funded.json() as { balanceMinor: number }).balanceMinor).toBe(10_000);

    const history = await app.inject({
      method: "GET",
      url: "/v1/ads/wallet/transactions",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect(history.statusCode).toBe(200);
    const txns = (history.json() as { data: Array<{ type: string }> }).data;
    expect(txns.some((row) => row.type === "CREDIT")).toBe(true);

    const replay = await app.inject({
      method: "POST",
      url: "/v1/ads/wallet/top-ups/verify",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        razorpayOrderId: session.razorpayOrderId,
        razorpayPaymentId: "pay_test",
        razorpaySignature: process.env.RAZORPAY_KEY_SECRET
          ? createHmac("sha256", process.env.RAZORPAY_KEY_SECRET)
              .update(`${session.razorpayOrderId}|pay_test`)
              .digest("hex")
          : "sig_test",
      },
    });
    expect(replay.statusCode).toBe(200);
    expect((replay.json() as { balanceMinor: number }).balanceMinor).toBe(10_000);
  }, 90_000);

  it("debits the ad wallet on click and refuses when the balance is too low", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const startsAt = new Date(Date.now() - 60_000).toISOString();
    const endsAt = new Date(Date.now() + 86_400_000).toISOString();

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Wallet Click Promo",
        adType: "SPONSORED_VENDOR",
        budgetMinor: 50_000,
        bidAmountMinor: 500,
        startsAt,
        endsAt,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const { id: campaignId } = createResponse.json() as { id: string };
    await approveCampaign(campaignId);
    const detail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const adId = (detail.json() as { ad: { id: string } }).ad.id;

    const unfundedClick = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/click`,
    });
    expect(unfundedClick.statusCode).toBe(422);

    await fundAdWallet(vendor.accessToken, 10_000);

    const click = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/click`,
    });
    expect(click.statusCode).toBe(200);

    const after = await app.inject({
      method: "GET",
      url: "/v1/ads/wallet",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect((after.json() as { balanceMinor: number }).balanceMinor).toBe(9_900);

    const history = await app.inject({
      method: "GET",
      url: "/v1/ads/wallet/transactions",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const txns = (
      history.json() as { data: Array<{ type: string; amountMinor: number }> }
    ).data;
    expect(txns.some((row) => row.type === "DEBIT" && row.amountMinor === 100)).toBe(
      true,
    );
  }, 90_000);

  it("keeps submitted campaigns pending until an admin approves them", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const window = campaignWindow();
    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Pending Search Promo",
        adType: "SPONSORED_PRODUCT",
        productId: vendor.productId,
        budgetMinor: 10_000,
        bidAmountMinor: 500,
        ...window,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as { id: string; status: string };
    expect(created.status).toBe("PENDING");

    await fundAdWallet(vendor.accessToken, 10_000);
    const detail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${created.id}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const adId = (detail.json() as { ad: { id: string } }).ad.id;

    const pendingPlacements = await app.inject({
      method: "GET",
      url: `/v1/ads/placements/search?query=${encodeURIComponent(vendor.productName)}&lat=23.2599&lng=77.4126`,
    });
    expect(pendingPlacements.statusCode).toBe(200);
    const pending = pendingPlacements.json() as {
      data: Array<{ id: string }>;
    };
    expect(pending.data.some((item) => item.id === adId)).toBe(false);

    const pendingClick = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/click`,
    });
    expect(pendingClick.statusCode).toBe(422);

    await approveCampaign(created.id);
    const after = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${created.id}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect((after.json() as { status: string }).status).toBe("ACTIVE");

    const liveClick = await app.inject({
      method: "POST",
      url: `/v1/ads/${adId}/click`,
    });
    expect(liveClick.statusCode).toBe(200);
  }, 90_000);

  it("never serves a rejected campaign", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const window = campaignWindow();
    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Rejected Promo",
        adType: "SPONSORED_VENDOR",
        budgetMinor: 10_000,
        bidAmountMinor: 500,
        ...window,
      },
    });
    const campaignId = (createResponse.json() as { id: string }).id;
    await reviewCampaign(campaignId, "REJECT");

    const detail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    expect((detail.json() as { status: string }).status).toBe("REJECTED");

    await fundAdWallet(vendor.accessToken, 10_000);
    const adId = (detail.json() as { ad: { id: string } }).ad.id;
    const home = await app.inject({
      method: "GET",
      url: "/v1/ads/placements/home?lat=23.2599&lng=77.4126",
    });
    expect(
      (home.json() as { data: Array<{ id: string }> }).data.some(
        (item) => item.id === adId,
      ),
    ).toBe(false);

    const token = await adminToken();
    const again = await app.inject({
      method: "POST",
      url: `/v1/admin/ad-campaigns/${campaignId}/review`,
      headers: { authorization: `Bearer ${token}` },
      payload: { action: "APPROVE" },
    });
    expect(again.statusCode).toBe(422);
  }, 90_000);

  it("charges the GSP clearing price of second bid plus one paise", async () => {
    if (!hasDatabase) return;

    const high = await createVendorWithProduct();
    const low = await createVendorWithProduct();
    const window = campaignWindow();

    async function boostJob(
      accessToken: string,
      bidAmountMinor: number,
    ) {
      const job = await app.inject({
        method: "POST",
        url: "/v1/vendors/me/jobs",
        headers: { authorization: `Bearer ${accessToken}` },
        payload: {
          title: `Auction Job ${bidAmountMinor} ${Date.now()}`,
          salaryMaxMinor: 1_500_000,
        },
      });
      expect(job.statusCode).toBe(200);
      const jobId = (job.json() as { id: string }).id;
      const campaign = await app.inject({
        method: "POST",
        url: "/v1/ads/campaigns",
        headers: { authorization: `Bearer ${accessToken}` },
        payload: {
          name: `Job Boost ${bidAmountMinor}`,
          adType: "JOB_BOOST",
          jobId,
          budgetMinor: 50_000,
          bidAmountMinor,
          ...window,
        },
      });
      expect(campaign.statusCode).toBe(200);
      const campaignId = (campaign.json() as { id: string }).id;
      await approveCampaign(campaignId);
      await fundAdWallet(accessToken, 50_000);
      const detail = await app.inject({
        method: "GET",
        url: `/v1/ads/campaigns/${campaignId}`,
        headers: { authorization: `Bearer ${accessToken}` },
      });
      return (detail.json() as { ad: { id: string } }).ad.id;
    }

    const highBid = 12_500;
    const lowBid = 8_800;
    const highAdId = await boostJob(high.accessToken, highBid);
    const lowAdId = await boostJob(low.accessToken, lowBid);

    const placements = await app.inject({
      method: "GET",
      url: "/v1/ads/placements/jobs?lat=23.2599&lng=77.4126",
    });
    expect(placements.statusCode).toBe(200);
    const ranked = (placements.json() as { data: Array<{ id: string }> }).data;
    const highIndex = ranked.findIndex((item) => item.id === highAdId);
    const lowIndex = ranked.findIndex((item) => item.id === lowAdId);
    expect(highIndex).toBeGreaterThanOrEqual(0);
    expect(lowIndex).toBeGreaterThan(highIndex);

    const impression = await app.inject({
      method: "POST",
      url: `/v1/ads/${highAdId}/impression?placement=jobs`,
    });
    expect(impression.statusCode).toBe(200);

    const click = await app.inject({
      method: "POST",
      url: `/v1/ads/${highAdId}/click?placement=jobs`,
    });
    expect(click.statusCode).toBe(200);
    const chargedMinor = (click.json() as { chargedMinor: number })
      .chargedMinor;
    expect(chargedMinor).toBeGreaterThanOrEqual(100);
    expect(chargedMinor).toBeLessThanOrEqual(highBid);
    if (highIndex === 0 && ranked[1]?.id === lowAdId) {
      expect(chargedMinor).toBe(lowBid + 1);
    }

    const wallet = await app.inject({
      method: "GET",
      url: "/v1/ads/wallet",
      headers: { authorization: `Bearer ${high.accessToken}` },
    });
    expect((wallet.json() as { balanceMinor: number }).balanceMinor).toBe(
      50_000 - chargedMinor,
    );
  }, 90_000);

  it("serves category boosts only for the targeted category", async () => {
    if (!hasDatabase) return;

    const categoriesResponse = await app.inject({
      method: "GET",
      url: "/v1/categories",
    });
    const categories = (
      categoriesResponse.json() as { data: Array<{ id: string; slug: string }> }
    ).data;
    if (categories.length === 0) return;
    const category = categories[0]!;

    const vendor = await createVendorWithProduct();
    const window = campaignWindow();
    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Kirana Boost",
        adType: "CATEGORY_BOOST",
        categoryId: category.id,
        budgetMinor: 10_000,
        bidAmountMinor: 500,
        ...window,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const campaignId = (createResponse.json() as { id: string }).id;
    await approveCampaign(campaignId);
    await fundAdWallet(vendor.accessToken, 10_000);

    const detail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const adId = (detail.json() as { ad: { id: string } }).ad.id;

    const matching = await app.inject({
      method: "GET",
      url: `/v1/ads/placements/category?categoryId=${category.id}&lat=23.2599&lng=77.4126`,
    });
    expect(matching.statusCode).toBe(200);
    expect(
      (matching.json() as { data: Array<{ id: string }> }).data.some(
        (item) => item.id === adId,
      ),
    ).toBe(true);

    const bySlug = await app.inject({
      method: "GET",
      url: `/v1/ads/placements/category?category=${encodeURIComponent(category.slug)}&lat=23.2599&lng=77.4126`,
    });
    expect(
      (bySlug.json() as { data: Array<{ id: string }> }).data.some(
        (item) => item.id === adId,
      ),
    ).toBe(true);

    const other = await app.inject({
      method: "GET",
      url: "/v1/ads/placements/category?categoryId=00000000-0000-4000-8000-000000000099&lat=23.2599&lng=77.4126",
    });
    expect(
      (other.json() as { data: Array<{ id: string }> }).data.some(
        (item) => item.id === adId,
      ),
    ).toBe(false);
  }, 90_000);

  it("pins a job boost at the top of the jobs list", async () => {
    if (!hasDatabase) return;

    const vendor = await createVendorWithProduct();
    const job = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/jobs",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        title: `Pinned Cook ${Date.now()}`,
        salaryMaxMinor: 1_200_000,
      },
    });
    expect(job.statusCode).toBe(200);
    const jobId = (job.json() as { id: string }).id;

    const window = campaignWindow();
    const campaign = await app.inject({
      method: "POST",
      url: "/v1/ads/campaigns",
      headers: { authorization: `Bearer ${vendor.accessToken}` },
      payload: {
        name: "Pin this job",
        adType: "JOB_BOOST",
        jobId,
        budgetMinor: 50_000,
        bidAmountMinor: 40_000,
        ...window,
      },
    });
    expect(campaign.statusCode).toBe(200);
    const campaignId = (campaign.json() as { id: string }).id;
    await approveCampaign(campaignId);
    await fundAdWallet(vendor.accessToken, 50_000);

    const detail = await app.inject({
      method: "GET",
      url: `/v1/ads/campaigns/${campaignId}`,
      headers: { authorization: `Bearer ${vendor.accessToken}` },
    });
    const adId = (detail.json() as { ad: { id: string } }).ad.id;

    const list = await app.inject({
      method: "GET",
      url: "/v1/jobs?lat=23.2599&lng=77.4126",
    });
    expect(list.statusCode).toBe(200);
    const rows = (
      list.json() as {
        data: Array<{
          id: string;
          isBoosted?: boolean;
          isSponsored?: boolean;
          adId?: string | null;
        }>;
      }
    ).data;
    const boosted = rows.find((row) => row.id === jobId);
    expect(boosted).toBeTruthy();
    expect(boosted?.isBoosted).toBe(true);
    expect(boosted?.isSponsored).toBe(true);
    expect(boosted?.adId).toBe(adId);
    expect(rows.findIndex((row) => row.id === jobId)).toBeLessThan(3);
  }, 90_000);
});
