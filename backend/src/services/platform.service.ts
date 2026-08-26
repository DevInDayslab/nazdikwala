import type { Repositories } from "../repositories/index.js";
import { conflict, notFound } from "../utils/errors.js";

export class ReportService {
  constructor(private readonly repos: Repositories) {}

  async createReport(
    userId: string,
    input: {
      vendorId?: string;
      productId?: string;
      orderId?: string;
      reason:
        | "fraud"
        | "fake_listing"
        | "poor_service"
        | "wrong_items"
        | "harassment"
        | "other";
      details?: string;
    },
  ) {
    if (!input.vendorId && !input.productId) {
      throw conflict("vendorId or productId is required");
    }

    const report = await this.repos.report.create({
      reporterUserId: userId,
      vendorId: input.vendorId,
      productId: input.productId,
      orderId: input.orderId,
      reason: input.reason,
      details: input.details?.trim(),
    });

    return {
      id: report.id,
      status: report.status,
      createdAt: report.createdAt.toISOString(),
    };
  }
}

export class DeviceService {
  constructor(private readonly repos: Repositories) {}

  async registerDevice(
    userId: string,
    input: { fcmToken: string; platform: string; appVersion?: string },
  ) {
    const device = await this.repos.device.upsertDevice({
      userId,
      fcmToken: input.fcmToken,
      platform: input.platform,
      appVersion: input.appVersion,
    });
    return {
      id: device.id,
      platform: device.platform,
      isActive: device.isActive,
    };
  }

  async unregisterDevice(userId: string, fcmToken: string) {
    await this.repos.device.deactivateToken(userId, fcmToken);
    return { success: true };
  }
}

export class AdsService {
  constructor(private readonly repos: Repositories) {}

  async listActiveCampaigns(vendorId?: string) {
    const campaigns = await this.repos.ad.listActiveCampaigns(vendorId);
    const result = [];
    for (const campaign of campaigns) {
      const impressions = await this.repos.ad.countEvents(
        campaign.id,
        "IMPRESSION",
      );
      const clicks = await this.repos.ad.countEvents(campaign.id, "CLICK");
      result.push({
        id: campaign.id,
        vendorId: campaign.vendorId,
        name: campaign.name,
        campaignType: campaign.campaignType,
        status: campaign.status,
        startsAt: campaign.startsAt.toISOString(),
        endsAt: campaign.endsAt?.toISOString() ?? null,
        impressions,
        clicks,
      });
    }
    return result;
  }

  async createCampaign(
    userId: string,
    input: {
      name: string;
      campaignType: string;
      dailyBudgetMinor?: number;
      startsAt: string;
      endsAt?: string;
    },
  ) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }

    const campaign = await this.repos.ad.createCampaign({
      vendorId: vendor.id,
      name: input.name.trim(),
      campaignType: input.campaignType,
      status: "ACTIVE",
      dailyBudgetMinor: input.dailyBudgetMinor,
      startsAt: new Date(input.startsAt),
      endsAt: input.endsAt ? new Date(input.endsAt) : null,
    });

    return {
      id: campaign.id,
      status: campaign.status,
    };
  }

  async recordEvent(input: {
    campaignId: string;
    vendorId: string;
    eventType: "IMPRESSION" | "CLICK" | "WHATSAPP_LEAD";
    userId?: string;
    metadata?: Record<string, unknown>;
  }) {
    const event = await this.repos.ad.recordEvent(input);
    return { id: event.id };
  }
}

export class MasterCatalogService {
  constructor(private readonly repos: Repositories) {}

  async search(query: string) {
    const products = await this.repos.masterCatalog.search(query);
    return products.map((product) => ({
      id: product.id,
      name: product.name,
      brand: product.brand,
      categorySlug: product.categorySlug,
      imageUrl: product.imageUrl,
      suggestedMrpMinor: product.suggestedMrp
        ? Math.round(Number(product.suggestedMrp) * 100)
        : null,
    }));
  }
}

export class BillingBabaService {
  constructor(private readonly repos: Repositories) {}

  /**
   * Billing Baba external API is not available in this environment.
   * This service persists integration intent and exposes sync status only.
   */
  async connect(userId: string, externalStoreId?: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }

    const integration = await this.repos.integration.upsert({
      vendorId: vendor.id,
      provider: "BILLING_BABA",
      status: "PENDING",
      externalStoreId,
      lastError:
        "Billing Baba API credentials are not configured. Integration is queued.",
    });

    return {
      id: integration.id,
      provider: integration.provider,
      status: integration.status,
      externalStoreId: integration.externalStoreId,
      message:
        "Billing Baba sync is registered but external API credentials are required to complete connection.",
    };
  }

  async getStatus(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }

    const integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      "BILLING_BABA",
    );
    if (!integration) {
      return { connected: false };
    }

    return {
      connected: integration.status === "CONNECTED",
      status: integration.status,
      externalStoreId: integration.externalStoreId,
      lastSyncAt: integration.lastSyncAt?.toISOString() ?? null,
      lastError: integration.lastError,
    };
  }
}

export class VisualSearchService {
  /**
   * Visual search requires an external AI/vision provider.
   * Returns an empty result set until credentials are configured.
   */
  async identify(_input: {
    imageAssetId: string;
    lat: number;
    lng: number;
    radiusMeters: number;
  }) {
    return {
      matches: [] as Array<{
        productId: string;
        vendorId: string;
        name: string;
        confidence: number;
      }>,
      message:
        "Visual search provider is not configured. Upload succeeded; identification is unavailable.",
    };
  }
}
