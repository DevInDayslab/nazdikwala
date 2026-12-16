import {
  adCreativeChanged,
  type AdBannerDesign,
} from "../validators/ad-banner.js";
import type { Repositories } from "../repositories/index.js";
import type { WalletService } from "./wallet.service.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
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
const CATEGORY_PLACEMENT_LIMIT = 3;
const JOB_PLACEMENT_LIMIT = 3;
const IMPRESSION_DEDUPE_MINUTES = 30;
const RESERVE_PRICE_MINOR = 100;
const PROXIMITY_CAP_METERS = 10_000;

type AdType =
  | "SPONSORED_VENDOR"
  | "SPONSORED_PRODUCT"
  | "CATEGORY_BOOST"
  | "JOB_BOOST"
  | "HOMEPAGE_BANNER";

type PlacementKind = "home" | "search" | "category" | "jobs";

type CampaignCreateInput = {
  name: string;
  adType: AdType;
  productId?: string;
  categoryId?: string;
  jobId?: string;
  title?: string;
  imageUrl?: string;
  design?: AdBannerDesign;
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
  design?: AdBannerDesign;
};

type PlacementInput = {
  designed?: string;
  lat?: number;
  lng?: number;
  query?: string;
  categoryId?: string;
  category?: string;
  limit?: number;
};

type EligibleRow = Awaited<
  ReturnType<Repositories["ad"]["listEligibleAds"]>
>[number];

type RankedAd = {
  ad: EligibleRow["ad"];
  campaign: EligibleRow["campaign"];
  score: number;
  clearingPriceMinor: number;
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

  gspClearingPriceMinor(winnerBidMinor: number, secondBidMinor?: number) {
    if (secondBidMinor == null) {
      return Math.min(winnerBidMinor, RESERVE_PRICE_MINOR);
    }
    return Math.min(winnerBidMinor, secondBidMinor + 1);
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
            categoryId: ad.categoryId,
            jobId: ad.jobId,
            title: ad.title,
            imageUrl: toPublicMediaUrl(ad.imageUrl),
            design: ad.design,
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

    if (input.adType === "CATEGORY_BOOST") {
      if (!input.categoryId) {
        throw badRequest("categoryId is required for category boosts");
      }
      const category = await this.repos.vendor.findCategoryById(input.categoryId);
      if (!category) {
        throw notFound("Category not found");
      }
    }

    if (input.adType === "HOMEPAGE_BANNER") {
      if (!input.title?.trim()) {
        throw badRequest("A headline is required for a homepage banner");
      }
      if (!input.imageUrl && !vendor.coverImageUrl) {
        throw badRequest("A banner needs a poster or a shop banner image");
      }
    }

    let jobTitle: string | null = null;
    if (input.adType === "JOB_BOOST") {
      if (!input.jobId) {
        throw badRequest("jobId is required for job boosts");
      }
      const job = await this.repos.jobs.findById(input.jobId);
      if (!job || job.vendorId !== vendor.id) {
        throw notFound("Job not found");
      }
      if (job.status !== "ACTIVE") {
        throw unprocessable("Job must be active to boost");
      }
      if (job.expiresAt && job.expiresAt.getTime() <= Date.now()) {
        throw unprocessable("Job has expired");
      }
      jobTitle = job.title;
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
      (input.adType === "SPONSORED_PRODUCT"
        ? productRow!.product.name
        : input.adType === "JOB_BOOST"
          ? jobTitle!
          : vendor.name);

    const imageUrl = toPublicMediaUrl(
      input.imageUrl ??
        (input.adType === "SPONSORED_PRODUCT"
          ? productRow?.product.imageUrl
          : vendor.coverImageUrl) ??
        null,
    );

    await this.repos.ad.createAd({
      campaignId: campaign.id,
      vendorId: vendor.id,
      productId:
        input.adType === "SPONSORED_PRODUCT" ? input.productId! : null,
      categoryId:
        input.adType === "CATEGORY_BOOST" ? input.categoryId! : null,
      jobId: input.adType === "JOB_BOOST" ? input.jobId! : null,
      adType: input.adType,
      title,
      imageUrl,
      design: input.adType === "HOMEPAGE_BANNER" ? input.design : null,
      status: "ACTIVE",
    });

    return {
      id: campaign.id,
      status,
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
    if (campaign.status === "COMPLETED" || campaign.status === "REJECTED") {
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
    const ad = adsList[0];
    const next = {
      title: input.title,
      imageUrl: input.imageUrl ?? undefined,
      design: input.design,
    };
    let reviewed = updated!;
    if (ad && adCreativeChanged(ad, next)) {
      await this.repos.ad.updateAd(ad.id, {
        title: next.title?.trim() ?? ad.title,
        imageUrl: next.imageUrl ?? ad.imageUrl,
        design: next.design ?? ad.design,
      });
      if (campaign.status === "ACTIVE" || campaign.status === "PAUSED") {
        reviewed = (await this.repos.ad.updateCampaign(campaignId, {
          status: "PENDING",
        }))!;
      }
    }

    const refreshedAds = await this.repos.ad.listAdsByCampaign(campaignId);
    return this.serializeCampaign(reviewed, refreshedAds);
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
      status: campaign.status,
    };
  }

  private async resolveCategoryId(input: PlacementInput) {
    if (input.categoryId) {
      return input.categoryId;
    }
    if (!input.category?.trim()) {
      return undefined;
    }
    const bySlug = await this.repos.vendor.findCategoryBySlug(input.category);
    return bySlug?.id;
  }

  private placementFromAdType(adType: AdType): PlacementKind {
    switch (adType) {
      case "SPONSORED_PRODUCT":
        return "search";
      case "CATEGORY_BOOST":
        return "category";
      case "JOB_BOOST":
        return "jobs";
      default:
        return "home";
    }
  }

  private async filterServable(rows: EligibleRow[]): Promise<EligibleRow[]> {
    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);
    const vendorIds = [...new Set(rows.map((row) => row.ad.vendorId))];
    const balances = await this.repos.wallet.findAdBalancesByVendorIds(vendorIds);
    const servable: EligibleRow[] = [];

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

      if (row.ad.adType === "JOB_BOOST" && row.ad.jobId) {
        const job = await this.repos.jobs.findById(row.ad.jobId);
        if (
          !job ||
          job.status !== "ACTIVE" ||
          (job.expiresAt && job.expiresAt.getTime() <= Date.now())
        ) {
          continue;
        }
      }

      servable.push(row);
    }

    return servable;
  }

  private visibilityScore(input: {
    bidMinor: number;
    maxBidMinor: number;
    distanceMeters?: number;
    hasGeo: boolean;
    ratingAverage: number;
  }) {
    const bidNorm =
      input.maxBidMinor > 0 ? input.bidMinor / input.maxBidMinor : 1;
    const proximityNorm = input.hasGeo
      ? Math.max(0, 1 - (input.distanceMeters ?? PROXIMITY_CAP_METERS) / PROXIMITY_CAP_METERS)
      : 0.5;
    const ratingNorm = Math.min(1, Math.max(0, input.ratingAverage / 5));
    return 0.4 * bidNorm + 0.35 * proximityNorm + 0.25 * ratingNorm;
  }

  private async auction(
    rows: EligibleRow[],
    input: PlacementInput,
    limit: number,
  ): Promise<RankedAd[]> {
    const servable = await this.filterServable(rows);
    if (servable.length === 0) {
      return [];
    }

    const maxBid = Math.max(
      ...servable.map((row) => row.campaign.bidAmountMinor),
      0,
    );
    const hasGeo = input.lat != null && input.lng != null;
    const scored: RankedAd[] = [];

    for (const row of servable) {
      const vendor = await this.repos.vendor.findVerifiedById(row.ad.vendorId);
      if (!vendor) {
        continue;
      }

      let latitude = vendor.latitude ? Number(vendor.latitude) : null;
      let longitude = vendor.longitude ? Number(vendor.longitude) : null;
      if (row.ad.adType === "JOB_BOOST" && row.ad.jobId) {
        const job = await this.repos.jobs.findById(row.ad.jobId);
        if (job?.latitude && job.longitude) {
          latitude = Number(job.latitude);
          longitude = Number(job.longitude);
        }
      }

      let distanceMeters: number | undefined;
      if (hasGeo && latitude != null && longitude != null) {
        distanceMeters = haversineDistanceMeters(
          input.lat!,
          input.lng!,
          latitude,
          longitude,
        );
      }

      scored.push({
        ad: row.ad,
        campaign: row.campaign,
        score: this.visibilityScore({
          bidMinor: row.campaign.bidAmountMinor,
          maxBidMinor: maxBid,
          distanceMeters,
          hasGeo,
          ratingAverage: Number(vendor.ratingAverage),
        }),
        clearingPriceMinor: RESERVE_PRICE_MINOR,
      });
    }

    scored.sort((a, b) => {
      if (b.score !== a.score) {
        return b.score - a.score;
      }
      return b.campaign.bidAmountMinor - a.campaign.bidAmountMinor;
    });

    const unique: RankedAd[] = [];
    const seenVendors = new Set<string>();
    for (const row of scored) {
      if (seenVendors.has(row.ad.vendorId)) {
        continue;
      }
      seenVendors.add(row.ad.vendorId);
      unique.push(row);
    }

    for (let i = 0; i < unique.length; i++) {
      const next = unique[i + 1];
      unique[i]!.clearingPriceMinor = this.billing.gspClearingPriceMinor(
        unique[i]!.campaign.bidAmountMinor,
        next?.campaign.bidAmountMinor,
      );
    }

    return unique.slice(0, limit);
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
      imageUrl:
        toPublicMediaUrl(row.ad.imageUrl) ??
        toPublicMediaUrl(vendor.coverImageUrl),
      design: row.ad.design,
      isSponsored: true,
      label: "Sponsored",
      productId: row.ad.productId,
      categoryId: row.ad.categoryId,
      jobId: row.ad.jobId,
      vendor: {
        id: vendor.id,
        name: vendor.name,
        locality: vendor.locality,
        ratingAverage: Number(vendor.ratingAverage),
        coverImageUrl: toPublicMediaUrl(vendor.coverImageUrl),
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
          imageUrl: toPublicMediaUrl(product.imageUrl),
        },
      };
    }

    if (input.lat != null && input.lng != null && vendor.latitude && vendor.longitude) {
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

  private async serializeAuction(
    ranked: RankedAd[],
    input: PlacementInput,
  ) {
    const data = [];
    for (const row of ranked) {
      const placement = await this.serializePlacement(row, input);
      if (placement) {
        data.push(placement);
      }
    }
    return { data };
  }

  async getHomePlacements(input: PlacementInput) {
    // The home carousel shows only ads bought as a Homepage Banner.
    const eligible = await this.repos.ad.listEligibleAds({
      adType: "HOMEPAGE_BANNER",
    });
    // Older apps write the headline over the picture, which already has it.
    const rows =
      input.designed === "1"
        ? eligible
        : eligible.filter((row) => !row.ad.design);
    const limit = Math.min(input.limit ?? HOME_PLACEMENT_LIMIT, HOME_PLACEMENT_LIMIT);
    const ranked = await this.auction(rows, input, limit);
    return this.serializeAuction(ranked, input);
  }

  async getSearchPlacements(input: PlacementInput) {
    const rows = await this.repos.ad.listEligibleAds({
      adTypes: ["SPONSORED_VENDOR", "SPONSORED_PRODUCT"],
    });
    const limit = Math.min(
      input.limit ?? SEARCH_PLACEMENT_LIMIT,
      SEARCH_PLACEMENT_LIMIT,
    );
    const ranked = await this.auction(rows, input, limit);
    return this.serializeAuction(ranked, input);
  }

  async getCategoryPlacements(input: PlacementInput) {
    const categoryId = await this.resolveCategoryId(input);
    if (!categoryId) {
      return { data: [] };
    }
    const rows = await this.repos.ad.listEligibleAds({
      adType: "CATEGORY_BOOST",
      categoryId,
    });
    const limit = Math.min(
      input.limit ?? CATEGORY_PLACEMENT_LIMIT,
      CATEGORY_PLACEMENT_LIMIT,
    );
    const ranked = await this.auction(rows, { ...input, categoryId }, limit);
    return this.serializeAuction(ranked, input);
  }

  async getJobPlacements(input: PlacementInput) {
    const rows = await this.repos.ad.listEligibleAds({
      adType: "JOB_BOOST",
    });
    const limit = Math.min(input.limit ?? JOB_PLACEMENT_LIMIT, JOB_PLACEMENT_LIMIT);
    const ranked = await this.auction(rows, input, limit);
    return this.serializeAuction(ranked, input);
  }

  private async resolveClearingPrice(input: {
    adId: string;
    adType: AdType;
    categoryId?: string | null;
    placement?: PlacementKind;
    lat?: number;
    lng?: number;
    query?: string;
    categoryQueryId?: string;
  }) {
    const placement =
      input.placement ?? this.placementFromAdType(input.adType);
    const categoryId =
      placement === "category"
        ? (input.categoryQueryId ?? input.categoryId ?? undefined)
        : undefined;
    const rows = await this.repos.ad.listEligibleAds({
      adType:
        placement === "home"
          ? "HOMEPAGE_BANNER"
          : placement === "category"
            ? "CATEGORY_BOOST"
            : placement === "jobs"
              ? "JOB_BOOST"
              : undefined,
      adTypes:
        placement === "search"
          ? ["SPONSORED_VENDOR", "SPONSORED_PRODUCT"]
          : undefined,
      categoryId,
    });
    const ranked = await this.auction(
      rows,
      { lat: input.lat, lng: input.lng, query: input.query, categoryId },
      10,
    );
    const winner = ranked.find((item) => item.ad.id === input.adId);
    if (winner) {
      return winner.clearingPriceMinor;
    }
    const ad = await this.repos.ad.findAdById(input.adId);
    const campaign = ad
      ? await this.repos.ad.findCampaignById(ad.campaignId)
      : null;
    return Math.min(
      campaign?.bidAmountMinor ?? RESERVE_PRICE_MINOR,
      RESERVE_PRICE_MINOR,
    );
  }

  async recordImpression(
    adId: string,
    userId?: string,
    tracking?: {
      placement?: PlacementKind;
      categoryId?: string;
      lat?: number;
      lng?: number;
      query?: string;
    },
  ) {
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

    const clearingPriceMinor = await this.resolveClearingPrice({
      adId,
      adType: ad.adType,
      categoryId: ad.categoryId,
      placement: tracking?.placement,
      lat: tracking?.lat,
      lng: tracking?.lng,
      query: tracking?.query,
      categoryQueryId: tracking?.categoryId,
    });

    const event = await this.repos.ad.recordEvent({
      adId,
      vendorId: ad.vendorId,
      userId: userId ?? null,
      eventType: "IMPRESSION",
      placement:
        tracking?.placement ?? this.placementFromAdType(ad.adType),
      clearingPriceMinor,
    });

    return { id: event.id, deduplicated: false };
  }

  async recordClick(
    adId: string,
    userId?: string,
    tracking?: {
      placement?: PlacementKind;
      categoryId?: string;
      lat?: number;
      lng?: number;
      query?: string;
    },
  ) {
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

    const impressionSince = new Date(
      Date.now() - IMPRESSION_DEDUPE_MINUTES * 60_000,
    );
    const storedPrice = await this.repos.ad.findLatestImpressionClearingPrice({
      adId,
      userId,
      since: impressionSince,
    });
    const clearingPriceMinor =
      storedPrice ??
      (await this.resolveClearingPrice({
        adId,
        adType: ad.adType,
        categoryId: ad.categoryId,
        placement: tracking?.placement,
        lat: tracking?.lat,
        lng: tracking?.lng,
        query: tracking?.query,
        categoryQueryId: tracking?.categoryId,
      }));
    const chargeMinor = Math.min(
      Math.max(clearingPriceMinor, RESERVE_PRICE_MINOR),
      campaign.bidAmountMinor,
    );

    const charged = await this.repos.wallet.chargeAdClick({
      vendorId: campaign.vendorId,
      campaignId: campaign.id,
      amountMinor: chargeMinor,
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
      for (const campaignAd of campaignAds) {
        await this.repos.ad.updateAd(campaignAd.id, { status: "INACTIVE" });
      }
    }

    const event = await this.repos.ad.recordEvent({
      adId,
      vendorId: ad.vendorId,
      userId: userId ?? null,
      eventType: "CLICK",
      placement:
        tracking?.placement ?? this.placementFromAdType(ad.adType),
      clearingPriceMinor: chargeMinor,
    });

    return { id: event.id, chargedMinor: chargeMinor };
  }
}
