import type { Repositories } from "../repositories/index.js";
import type { WalletService } from "./wallet.service.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  badRequest,
  notFound,
  tooManyRequests,
  unprocessable,
} from "../utils/errors.js";
import { listResponse } from "../utils/response.js";

const HOME_PLACEMENT_LIMIT = 3;
const SEARCH_PLACEMENT_LIMIT = 2;
const IMPRESSION_DEDUPE_MINUTES = 30;

type CampaignCreateInput = {
  name: string;
  adType: "SPONSORED_VENDOR" | "SPONSORED_PRODUCT";
  productId?: string;
  title?: string;
  imageUrl?: string;
  budgetMinor: number;
  dailyBudgetMinor?: number;
  bidAmountMinor: number;
  startsAt: string;
  endsAt?: string;
  submit?: boolean;
};

type CampaignUpdateInput = {
  name?: string;
  budgetMinor?: number;
  dailyBudgetMinor?: number;
  bidAmountMinor?: number;
  startsAt?: string;
  endsAt?: string | null;
  title?: string;
  imageUrl?: string;
};

type PlacementInput = {
  lat?: number;
  lng?: number;
  query?: string;
  categoryId?: string;
  limit?: number;
};

type RankedAd = {
  ad: Awaited<ReturnType<Repositories["ad"]["listEligibleAds"]>>[number]["ad"];
  campaign: Awaited<
    ReturnType<Repositories["ad"]["listEligibleAds"]>
  >[number]["campaign"];
  score: number;
};

export class AdsBillingModule {
  canServeCampaign(campaign: {
    budgetMinor: number;
    spentMinor: number;
    dailyBudgetMinor: number | null;
    dailySpendMinor: number;
  }) {
    if (campaign.spentMinor >= campaign.budgetMinor) {
      return false;
    }
    if (
      campaign.dailyBudgetMinor != null &&
      campaign.dailySpendMinor >= campaign.dailyBudgetMinor
    ) {
      return false;
    }
    return true;
  }

  remainingBudgetMinor(campaign: {
    budgetMinor: number;
    spentMinor: number;
  }) {
    return Math.max(0, campaign.budgetMinor - campaign.spentMinor);
  }

  async chargeClick(
    repos: Repositories,
    campaignId: string,
    bidAmountMinor: number,
  ) {
    const updated = await repos.ad.incrementCampaignSpend(
      campaignId,
      bidAmountMinor,
    );
    if (!updated) {
      throw unprocessable("Campaign budget exhausted");
    }
    if (updated.spentMinor >= updated.budgetMinor) {
      await repos.ad.updateCampaign(campaignId, { status: "COMPLETED" });
      const campaignAds = await repos.ad.listAdsByCampaign(campaignId);
      for (const ad of campaignAds) {
        await repos.ad.updateAd(ad.id, { status: "INACTIVE" });
      }
    }
    return updated;
  }
}

export class AdsService {
  private readonly billing = new AdsBillingModule();

  constructor(
    private readonly repos: Repositories,
    private readonly wallet: WalletService,
  ) {}

  private async requireVendor(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    return vendor;
  }

  async getAdWallet(userId: string) {
    const vendor = await this.requireVendor(userId);
    return this.wallet.getAdWallet(vendor.id);
  }

  async listAdWalletTransactions(userId: string, limit = 20) {
    const vendor = await this.requireVendor(userId);
    const wallet = await this.wallet.getWalletByKey(
      {
        ownerType: "VENDOR",
        ownerId: vendor.id,
        walletType: "AD",
      },
      limit,
    );
    return { data: wallet.transactions };
  }

  async createAdWalletTopUp(userId: string, amountMinor: number) {
    const vendor = await this.requireVendor(userId);
    return this.wallet.createAdTopUp(userId, vendor.id, amountMinor);
  }

  async verifyAdWalletTopUp(
    userId: string,
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
  ) {
    const vendor = await this.requireVendor(userId);
    return this.wallet.verifyAdTopUp(userId, vendor.id, input);
  }

  private async requireOwnedCampaign(userId: string, campaignId: string) {
    const vendor = await this.requireVendor(userId);
    const campaign = await this.repos.ad.findCampaignById(campaignId);
    if (!campaign || campaign.vendorId !== vendor.id) {
      throw notFound("Campaign not found");
    }
    return { vendor, campaign };
  }

  private validateCampaignDates(startsAt: Date, endsAt?: Date | null) {
    if (endsAt && endsAt <= startsAt) {
      throw badRequest("endsAt must be after startsAt");
    }
  }

  private validateBudgets(input: {
    budgetMinor: number;
    dailyBudgetMinor?: number;
    bidAmountMinor: number;
  }) {
    if (input.budgetMinor <= 0) {
      throw badRequest("budget must be greater than zero");
    }
    if (input.bidAmountMinor <= 0) {
      throw badRequest("bidAmount must be greater than zero");
    }
    if (input.bidAmountMinor > input.budgetMinor) {
      throw badRequest("bidAmount cannot exceed total budget");
    }
    if (
      input.dailyBudgetMinor != null &&
      (input.dailyBudgetMinor <= 0 ||
        input.dailyBudgetMinor > input.budgetMinor)
    ) {
      throw badRequest("dailyBudget must be between bid and total budget");
    }
  }

  private serializeCampaign(
    campaign: NonNullable<
      Awaited<ReturnType<Repositories["ad"]["findCampaignById"]>>
    >,
    adsList: Awaited<ReturnType<Repositories["ad"]["listAdsByCampaign"]>>,
  ) {
    const ad = adsList[0];
    return {
      id: campaign.id,
      vendorId: campaign.vendorId,
      name: campaign.name,
      status: campaign.status,
      budgetMinor: campaign.budgetMinor,
      spentMinor: campaign.spentMinor,
      remainingBudgetMinor: this.billing.remainingBudgetMinor(campaign),
      dailyBudgetMinor: campaign.dailyBudgetMinor,
      bidAmountMinor: campaign.bidAmountMinor,
      startsAt: campaign.startsAt.toISOString(),
      endsAt: campaign.endsAt?.toISOString() ?? null,
      createdAt: campaign.createdAt.toISOString(),
      updatedAt: campaign.updatedAt.toISOString(),
      ad: ad
        ? {
            id: ad.id,
            adType: ad.adType,
            productId: ad.productId,
            title: ad.title,
            imageUrl: ad.imageUrl,
            status: ad.status,
          }
        : null,
    };
  }

  async createCampaign(userId: string, input: CampaignCreateInput) {
    const vendor = await this.requireVendor(userId);
    this.validateBudgets(input);

    const startsAt = new Date(input.startsAt);
    const endsAt = input.endsAt ? new Date(input.endsAt) : null;
    this.validateCampaignDates(startsAt, endsAt);

    if (input.adType === "SPONSORED_PRODUCT") {
      if (!input.productId) {
        throw badRequest("productId is required for product promotions");
      }
      const productRow = await this.repos.catalog.findProductForVendor(
        input.productId,
        vendor.id,
      );
      if (!productRow) {
        throw notFound("Product not found");
      }
      const product = productRow.product;
      if (!product.isActive || !product.isAvailable) {
        throw unprocessable("Product must be active and available");
      }
    }

    const status = input.submit === false ? "DRAFT" : "PENDING";
    const campaign = await this.repos.ad.createCampaign({
      vendorId: vendor.id,
      name: input.name.trim(),
      status,
      budgetMinor: input.budgetMinor,
      spentMinor: 0,
      dailyBudgetMinor: input.dailyBudgetMinor ?? null,
      bidAmountMinor: input.bidAmountMinor,
      startsAt,
      endsAt,
    });

    const productRow =
      input.adType === "SPONSORED_PRODUCT" && input.productId
        ? await this.repos.catalog.findProductForVendor(
            input.productId,
            vendor.id,
          )
        : null;

    const title =
      input.title?.trim() ||
      (input.adType === "SPONSORED_VENDOR"
        ? vendor.name
        : productRow!.product.name);

    const imageUrl =
      input.imageUrl ??
      (input.adType === "SPONSORED_VENDOR"
        ? vendor.coverImageUrl
        : productRow?.product.imageUrl) ??
      null;

    await this.repos.ad.createAd({
      campaignId: campaign.id,
      vendorId: vendor.id,
      productId:
        input.adType === "SPONSORED_PRODUCT" ? input.productId! : null,
      adType: input.adType,
      title,
      imageUrl,
      status: "ACTIVE",
    });

    if (status === "PENDING") {
      await this.repos.ad.updateCampaign(campaign.id, { status: "ACTIVE" });
    }

    return {
      id: campaign.id,
      status: status === "PENDING" ? "ACTIVE" : status,
    };
  }

  async listCampaigns(userId: string, limit = 20, cursor?: string) {
    const vendor = await this.requireVendor(userId);
    const offset = cursor ? Number.parseInt(cursor, 10) || 0 : 0;
    const campaigns = await this.repos.ad.listCampaignsByVendor(
      vendor.id,
      limit + 1,
      offset,
    );
    const page = campaigns.slice(0, limit);
    const nextCursor =
      campaigns.length > limit ? String(offset + limit) : undefined;

    const data = [];
    for (const campaign of page) {
      const adsList = await this.repos.ad.listAdsByCampaign(campaign.id);
      data.push(this.serializeCampaign(campaign, adsList));
    }

    return listResponse(data, nextCursor);
  }

  async getCampaign(userId: string, campaignId: string) {
    const { campaign } = await this.requireOwnedCampaign(userId, campaignId);
    const adsList = await this.repos.ad.listAdsByCampaign(campaign.id);
    return this.serializeCampaign(campaign, adsList);
  }

  async updateCampaign(
    userId: string,
    campaignId: string,
    input: CampaignUpdateInput,
  ) {
    const { campaign } = await this.requireOwnedCampaign(userId, campaignId);
    if (campaign.status === "COMPLETED") {
      throw unprocessable("Completed campaigns cannot be updated");
    }

    const nextBudget = input.budgetMinor ?? campaign.budgetMinor;
    const nextBid = input.bidAmountMinor ?? campaign.bidAmountMinor;
    const nextDaily = input.dailyBudgetMinor ?? campaign.dailyBudgetMinor;
    this.validateBudgets({
      budgetMinor: nextBudget,
      bidAmountMinor: nextBid,
      dailyBudgetMinor: nextDaily ?? undefined,
    });

    const startsAt = input.startsAt
      ? new Date(input.startsAt)
      : campaign.startsAt;
    const endsAt =
      input.endsAt === null
        ? null
        : input.endsAt
          ? new Date(input.endsAt)
          : campaign.endsAt;
    this.validateCampaignDates(startsAt, endsAt);

    const updated = await this.repos.ad.updateCampaign(campaignId, {
      name: input.name?.trim(),
      budgetMinor: input.budgetMinor,
      dailyBudgetMinor: input.dailyBudgetMinor,
      bidAmountMinor: input.bidAmountMinor,
      startsAt: input.startsAt ? startsAt : undefined,
      endsAt: input.endsAt !== undefined ? endsAt : undefined,
    });

    const adsList = await this.repos.ad.listAdsByCampaign(campaignId);
    if (adsList[0] && (input.title || input.imageUrl !== undefined)) {
      const ad = adsList[0];
      await this.repos.ad.updateAd(ad.id, {
        title: input.title?.trim() ?? ad.title,
        imageUrl: input.imageUrl ?? ad.imageUrl,
      });
    }

    const refreshedAds = await this.repos.ad.listAdsByCampaign(campaignId);
    return this.serializeCampaign(updated!, refreshedAds);
  }

  async pauseCampaign(userId: string, campaignId: string) {
    const { campaign } = await this.requireOwnedCampaign(userId, campaignId);
    if (campaign.status !== "ACTIVE") {
      throw unprocessable("Only active campaigns can be paused");
    }
    const updated = await this.repos.ad.updateCampaign(campaignId, {
      status: "PAUSED",
    });
    const adsList = await this.repos.ad.listAdsByCampaign(campaignId);
    return this.serializeCampaign(updated!, adsList);
  }

  async resumeCampaign(userId: string, campaignId: string) {
    const { campaign } = await this.requireOwnedCampaign(userId, campaignId);
    if (campaign.status !== "PAUSED") {
      throw unprocessable("Only paused campaigns can be resumed");
    }
    if (campaign.spentMinor >= campaign.budgetMinor) {
      throw unprocessable("Campaign budget is exhausted");
    }
    const updated = await this.repos.ad.updateCampaign(campaignId, {
      status: "ACTIVE",
    });
    const adsList = await this.repos.ad.listAdsByCampaign(campaignId);
    return this.serializeCampaign(updated!, adsList);
  }

  async getCampaignAnalytics(userId: string, campaignId: string) {
    const { campaign } = await this.requireOwnedCampaign(userId, campaignId);
    const impressions = await this.repos.ad.countEventsByCampaign(
      campaignId,
      "IMPRESSION",
    );
    const clicks = await this.repos.ad.countEventsByCampaign(
      campaignId,
      "CLICK",
    );
    const ctr = impressions > 0 ? clicks / impressions : 0;

    return {
      campaignId: campaign.id,
      impressions,
      clicks,
      ctr: Number(ctr.toFixed(4)),
      spentMinor: campaign.spentMinor,
      remainingBudgetMinor: this.billing.remainingBudgetMinor(campaign),
      budgetMinor: campaign.budgetMinor,
    };
  }

  private async computeAdQuality(adId: string) {
    const impressions = await this.repos.ad.countEventsByAd(adId, "IMPRESSION");
    const clicks = await this.repos.ad.countEventsByAd(adId, "CLICK");
    if (impressions === 0) {
      return 0.05;
    }
    return Math.min(1, clicks / impressions);
  }

  private async rankEligibleAds(
    rows: Awaited<ReturnType<Repositories["ad"]["listEligibleAds"]>>,
    input: PlacementInput,
  ): Promise<RankedAd[]> {
    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);

    const ranked: RankedAd[] = [];
    const vendorIds = [...new Set(rows.map((row) => row.ad.vendorId))];
    const balances = await this.repos.wallet.findAdBalancesByVendorIds(vendorIds);
    for (const row of rows) {
      const walletBalanceMinor = toMinorUnits(
        parseNumeric(balances.get(row.ad.vendorId) ?? "0"),
      );
      if (walletBalanceMinor < row.campaign.bidAmountMinor) {
        continue;
      }
      const dailySpend = await this.repos.ad.getDailySpendMinor(
        row.campaign.id,
        startOfDay,
      );
      if (
        !this.billing.canServeCampaign({
          budgetMinor: row.campaign.budgetMinor,
          spentMinor: row.campaign.spentMinor,
          dailyBudgetMinor: row.campaign.dailyBudgetMinor,
          dailySpendMinor: dailySpend,
        })
      ) {
        if (row.campaign.spentMinor >= row.campaign.budgetMinor) {
          await this.repos.ad.updateCampaign(row.campaign.id, {
            status: "COMPLETED",
          });
        }
        continue;
      }

      const vendor = await this.repos.vendor.findVerifiedById(row.ad.vendorId);
      if (!vendor) {
        continue;
      }

      if (row.ad.adType === "SPONSORED_PRODUCT" && row.ad.productId) {
        const productRow = await this.repos.catalog.findProductWithInventory(
          row.ad.productId,
        );
        const product = productRow?.product;
        if (!product?.isActive || !product.isAvailable) {
          continue;
        }
      }

      let relevance = 0;
      if (input.categoryId && vendor.categoryId === input.categoryId) {
        relevance += 30;
      }
      if (
        input.lat != null &&
        input.lng != null &&
        vendor.latitude &&
        vendor.longitude
      ) {
        const distance = haversineDistanceMeters(
          input.lat,
          input.lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        );
        relevance += Math.max(0, 40 - distance / 250);
      }
      if (input.query?.trim()) {
        const q = input.query.trim().toLowerCase();
        const haystack = [
          row.ad.title,
          vendor.name,
          vendor.locality,
        ]
          .filter(Boolean)
          .join(" ")
          .toLowerCase();
        if (haystack.includes(q)) {
          relevance += 30;
        }
      }

      const quality = await this.computeAdQuality(row.ad.id);
      const score =
        relevance + row.campaign.bidAmountMinor / 100 + quality * 50;

      ranked.push({ ad: row.ad, campaign: row.campaign, score });
    }

    return ranked.sort((a, b) => b.score - a.score);
  }

  private async serializePlacement(row: RankedAd, input: PlacementInput) {
    const vendor = await this.repos.vendor.findVerifiedById(row.ad.vendorId);
    if (!vendor) {
      return null;
    }

    const base = {
      id: row.ad.id,
      campaignId: row.campaign.id,
      vendorId: row.ad.vendorId,
      adType: row.ad.adType,
      title: row.ad.title,
      imageUrl: row.ad.imageUrl,
      isSponsored: true,
      label: "Sponsored",
      vendor: {
        id: vendor.id,
        name: vendor.name,
        locality: vendor.locality,
        ratingAverage: Number(vendor.ratingAverage),
        coverImageUrl: vendor.coverImageUrl,
      },
    };

    if (row.ad.adType === "SPONSORED_PRODUCT" && row.ad.productId) {
      const productRow = await this.repos.catalog.findProductWithInventory(
        row.ad.productId,
      );
      const product = productRow?.product;
      if (!product) {
        return null;
      }
      return {
        ...base,
        product: {
          id: product.id,
          name: product.name,
          priceMinor: Math.round(Number(product.price) * 100),
          imageUrl: product.imageUrl,
        },
      };
    }

    if (input.lat != null && input.lng != null) {
      const distanceMeters = haversineDistanceMeters(
        input.lat,
        input.lng,
        Number(vendor.latitude),
        Number(vendor.longitude),
      );
      return { ...base, distanceMeters };
    }

    return base;
  }

  async getHomePlacements(input: PlacementInput) {
    const rows = await this.repos.ad.listEligibleAds({
      adType: "SPONSORED_VENDOR",
    });
    const ranked = await this.rankEligibleAds(rows, input);
    const limit = Math.min(input.limit ?? HOME_PLACEMENT_LIMIT, HOME_PLACEMENT_LIMIT);
    const selected = ranked.slice(0, limit);

    const data = [];
    for (const row of selected) {
      const placement = await this.serializePlacement(row, input);
      if (placement) {
        data.push(placement);
      }
    }

    return { data };
  }

  async getSearchPlacements(input: PlacementInput) {
    const rows = await this.repos.ad.listEligibleAds();
    const ranked = await this.rankEligibleAds(rows, input);
    const limit = Math.min(
      input.limit ?? SEARCH_PLACEMENT_LIMIT,
      SEARCH_PLACEMENT_LIMIT,
    );
    const selected = ranked.slice(0, limit);

    const data = [];
    for (const row of selected) {
      const placement = await this.serializePlacement(row, input);
      if (placement) {
        data.push(placement);
      }
    }

    return { data };
  }

  async recordImpression(adId: string, userId?: string) {
    const ad = await this.repos.ad.findAdById(adId);
    if (!ad || ad.status !== "ACTIVE") {
      throw notFound("Ad not found");
    }

    const since = new Date(Date.now() - IMPRESSION_DEDUPE_MINUTES * 60_000);
    const duplicate = await this.repos.ad.hasRecentEvent({
      adId,
      eventType: "IMPRESSION",
      userId,
      since,
    });
    if (duplicate) {
      return { id: null, deduplicated: true };
    }

    const event = await this.repos.ad.recordEvent({
      adId,
      vendorId: ad.vendorId,
      userId: userId ?? null,
      eventType: "IMPRESSION",
    });

    return { id: event.id, deduplicated: false };
  }

  async recordClick(adId: string, userId?: string) {
    const ad = await this.repos.ad.findAdById(adId);
    if (!ad || ad.status !== "ACTIVE") {
      throw notFound("Ad not found");
    }

    const campaign = await this.repos.ad.findCampaignById(ad.campaignId);
    if (!campaign || campaign.status !== "ACTIVE") {
      throw unprocessable("Campaign is not active");
    }

    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);
    const dailySpend = await this.repos.ad.getDailySpendMinor(
      campaign.id,
      startOfDay,
    );
    if (
      !this.billing.canServeCampaign({
        budgetMinor: campaign.budgetMinor,
        spentMinor: campaign.spentMinor,
        dailyBudgetMinor: campaign.dailyBudgetMinor,
        dailySpendMinor: dailySpend,
      })
    ) {
      throw unprocessable("Campaign budget exhausted");
    }

    const since = new Date(Date.now() - 5_000);
    const duplicate = await this.repos.ad.hasRecentEvent({
      adId,
      eventType: "CLICK",
      userId,
      since,
    });
    if (duplicate) {
      throw tooManyRequests("Duplicate click ignored");
    }

    const charged = await this.repos.wallet.chargeAdClick({
      vendorId: campaign.vendorId,
      campaignId: campaign.id,
      amountMinor: campaign.bidAmountMinor,
    });
    if (!charged.ok) {
      throw unprocessable(
        charged.reason === "INSUFFICIENT_WALLET"
          ? "Ad wallet balance insufficient"
          : "Campaign budget exhausted",
      );
    }
    if (charged.spentMinor >= charged.budgetMinor) {
      await this.repos.ad.updateCampaign(campaign.id, { status: "COMPLETED" });
      const campaignAds = await this.repos.ad.listAdsByCampaign(campaign.id);
      for (const ad of campaignAds) {
        await this.repos.ad.updateAd(ad.id, { status: "INACTIVE" });
      }
    }

    const event = await this.repos.ad.recordEvent({
      adId,
      vendorId: ad.vendorId,
      userId: userId ?? null,
      eventType: "CLICK",
    });

    return { id: event.id };
  }
}
