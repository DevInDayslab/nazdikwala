import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { masterProductRequests } from "../db/schema/platform.js";
import { boundingBox } from "../repositories/vendor.repository.js";
import { conflict, notFound, unprocessable } from "../utils/errors.js";
import { fromMinorUnits, toMinorUnits } from "../utils/money.js";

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

  async createRequest(
    userId: string,
    input: {
      name: string;
      description: string;
      mrpMinor: number;
      imageUrl?: string;
      categorySlug?: string;
    },
  ) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    const request = await this.repos.masterCatalog.createRequest({
      requestedByUserId: userId,
      vendorId: vendor?.id,
      name: input.name.trim(),
      description: input.description.trim(),
      mrp: fromMinorUnits(input.mrpMinor),
      imageUrl: input.imageUrl,
      categorySlug: input.categorySlug,
    });
    if (!request) {
      throw unprocessable("Could not create product request");
    }
    return serializeMasterProductRequest(request);
  }
}

function serializeMasterProductRequest(
  row: typeof masterProductRequests.$inferSelect,
) {
  return {
    id: row.id,
    requestedByUserId: row.requestedByUserId,
    vendorId: row.vendorId,
    name: row.name,
    description: row.description,
    mrpMinor: toMinorUnits(row.mrp),
    imageUrl: row.imageUrl,
    categorySlug: row.categorySlug,
    status: row.status,
    adminNotes: row.adminNotes,
    masterProductId: row.masterProductId,
    createdAt: row.createdAt.toISOString(),
    reviewedAt: row.reviewedAt?.toISOString() ?? null,
  };
}

export { serializeMasterProductRequest };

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
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async identify(input: {
    imageAssetId: string;
    lat: number;
    lng: number;
    radiusMeters: number;
  }) {
    const asset = await this.repos.media.findById(input.imageAssetId);
    if (!asset) {
      throw notFound("Image asset not found");
    }

    const labels = await this.identifyLabels(asset.url);
    if (labels === null) {
      return {
        matches: [],
        providerAvailable: false,
        message:
          "Visual identification is not configured. Set VISUAL_SEARCH_API_URL and VISUAL_SEARCH_API_KEY to enable nearby in-stock matches.",
      };
    }

    if (labels.length === 0) {
      return {
        matches: [],
        providerAvailable: true,
        message: "No products could be identified in this photo.",
      };
    }

    const box = boundingBox(input.lat, input.lng, input.radiusMeters);
    const vendors = await this.repos.vendor.discoverCandidates({
      minLat: box.minLat,
      maxLat: box.maxLat,
      minLng: box.minLng,
      maxLng: box.maxLng,
      lat: input.lat,
      lng: input.lng,
      limit: 40,
    });

    const matches: Array<{
      productId: string;
      vendorId: string;
      name: string;
      confidence: number;
      imageUrl?: string | null;
    }> = [];
    const needles = labels.map((label) => label.toLowerCase());

    for (const vendor of vendors) {
      const products = await this.repos.catalog.listAvailableProductsByVendor(
        vendor.id,
      );
      for (const row of products) {
        const haystack = `${row.product.name} ${row.product.subtitle ?? ""}`.toLowerCase();
        const hit = needles.find((needle) => haystack.includes(needle));
        if (!hit) continue;
        matches.push({
          productId: row.product.id,
          vendorId: vendor.id,
          name: row.product.name,
          confidence: 0.8,
          imageUrl: row.product.imageUrl,
        });
        if (matches.length >= 12) break;
      }
      if (matches.length >= 12) break;
    }

    return {
      matches,
      providerAvailable: true,
      message:
        matches.length > 0
          ? "Nearby in-stock products matching this photo."
          : "No nearby in-stock products matched the identified item.",
    };
  }

  private async identifyLabels(imageUrl: string | null): Promise<string[] | null> {
    if (!this.config.visualSearch.apiUrl || !this.config.visualSearch.apiKey) {
      return null;
    }
    if (!imageUrl) {
      throw unprocessable("Uploaded image is not available for identification");
    }

    const response = await fetch(this.config.visualSearch.apiUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${this.config.visualSearch.apiKey}`,
      },
      body: JSON.stringify({ imageUrl }),
    });
    if (!response.ok) {
      throw unprocessable("Visual identification provider failed");
    }
    const payload = (await response.json()) as {
      labels?: string[];
      name?: string;
    };
    const labels = [
      ...(payload.labels ?? []),
      ...(payload.name ? [payload.name] : []),
    ]
      .map((label) => label.trim())
      .filter(Boolean);
    return labels;
  }
}
