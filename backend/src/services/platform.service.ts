import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { MediaService } from "./media.service.js";
import { masterProductRequests } from "../db/schema/platform.js";
import { boundingBox } from "../repositories/vendor.repository.js";
import {
  AppError,
  badRequest,
  conflict,
  forbidden,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { classifyVisualSearch } from "../utils/gemini-visual-search.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { fromMinorUnits, toMinorUnits } from "../utils/money.js";
import {
  productMatchKind,
  rankVisualSearchHits,
  type VisualSearchHit,
} from "../utils/visual-search-match.js";

export class ReportService {
  constructor(private readonly repos: Repositories) {}

  async createReport(
    userId: string,
    input: {
      vendorId?: string;
      productId?: string;
      orderId?: string;
      reportedUserId?: string;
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
    const customerTarget = Boolean(input.vendorId || input.productId);
    const vendorCustomerTarget = Boolean(
      input.reportedUserId ||
        (input.orderId && !input.vendorId && !input.productId),
    );

    if (vendorCustomerTarget) {
      return this.createVendorCustomerReport(userId, input);
    }

    if (!customerTarget) {
      throw conflict("vendorId or productId is required");
    }
    if (input.reportedUserId) {
      throw badRequest("reportedUserId is not allowed when reporting a vendor");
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

  private async createVendorCustomerReport(
    userId: string,
    input: {
      orderId?: string;
      reportedUserId?: string;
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
    const reporter = await this.repos.user.getById(userId);
    if (!reporter || reporter.role !== "VENDOR") {
      throw forbidden("Only vendors can report customers");
    }

    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw forbidden("Vendor profile not found");
    }

    let reportedUserId = input.reportedUserId;
    let orderId = input.orderId;

    if (orderId) {
      const order = await this.repos.order.findByIdForVendor(
        orderId,
        vendor.id,
      );
      if (!order) {
        throw notFound("Order not found");
      }
      if (reportedUserId && reportedUserId !== order.userId) {
        throw badRequest("reportedUserId does not match order customer");
      }
      reportedUserId = order.userId;
    }

    if (!reportedUserId) {
      throw badRequest("reportedUserId or orderId is required");
    }
    if (reportedUserId === userId) {
      throw badRequest("Cannot report yourself");
    }

    const reported = await this.repos.user.getById(reportedUserId);
    if (!reported || reported.role !== "CUSTOMER") {
      throw badRequest("Reported user must be a customer");
    }

    const linkedByConversation =
      await this.repos.messaging.findConversationByCustomerAndVendor(
        reportedUserId,
        vendor.id,
      );

    let linkedByOrder = Boolean(orderId);
    if (!linkedByConversation && !linkedByOrder) {
      throw forbidden(
        "You can only report customers you have chatted or transacted with",
      );
    }

    const report = await this.repos.report.create({
      reporterUserId: userId,
      vendorId: vendor.id,
      orderId,
      reportedUserId,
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

  serialize(product: {
    id: string;
    sku: string | null;
    name: string;
    brand: string | null;
    categorySlug: string | null;
    section: string | null;
    quantityLabel: string | null;
    kind: "product" | "dish" | "service";
    imageUrl: string | null;
    suggestedMrp: string | null;
    isVeg: boolean | null;
  }) {
    return {
      id: product.id,
      sku: product.sku,
      name: product.name,
      brand: product.brand,
      categorySlug: product.categorySlug,
      section: product.section,
      quantityLabel: product.quantityLabel,
      kind: product.kind,
      imageUrl: product.imageUrl,
      isVeg: product.isVeg,
      suggestedMrpMinor: product.suggestedMrp
        ? Math.round(Number(product.suggestedMrp) * 100)
        : null,
    };
  }

  async search(query: string, categorySlug?: string) {
    const products = await this.repos.masterCatalog.search(
      query,
      20,
      categorySlug,
    );
    return products.map((product) => this.serialize(product));
  }

  async list(input: {
    categorySlug?: string;
    q?: string;
    kind?: "product" | "dish" | "service";
  }) {
    const products = await this.repos.masterCatalog.listByCategory({
      categorySlug: input.categorySlug,
      query: input.q,
      kind: input.kind,
    });
    const filters = [
      ...new Set(
        products
          .map((product) => product.section)
          .filter((section): section is string => Boolean(section)),
      ),
    ];
    return {
      filters,
      data: products.map((product) => this.serialize(product)),
    };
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

export class VisualSearchService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly media: MediaService,
  ) {}

  async identify(
    userId: string,
    input: {
      imageAssetId: string;
      lat: number;
      lng: number;
      radiusMeters: number;
    },
  ) {
    if (!this.config.gemini.apiKey) {
      return {
        matches: [],
        providerAvailable: false,
        message:
          "Visual identification is not configured. Set GEMINI_API_KEY to enable nearby in-stock matches.",
      };
    }

    const categories = await this.repos.vendor.listCategories();
    if (categories.length === 0) {
      return {
        matches: [],
        providerAvailable: true,
        message: "No products could be identified in this photo.",
      };
    }

    let classification;
    try {
      const original = await this.media.readContent(userId, input.imageAssetId);
      classification = await classifyVisualSearch({
        apiKey: this.config.gemini.apiKey,
        bytes: original.bytes,
        mimeType: original.mimeType,
        categories: categories.map((category) => ({
          slug: category.slug,
          name: category.name,
        })),
      });
    } catch (error) {
      if (error instanceof AppError && error.statusCode === 422) {
        return {
          matches: [],
          providerAvailable: true,
          message: error.message,
        };
      }
      throw error;
    }

    if (
      !classification ||
      (!classification.query && classification.labels.length === 0)
    ) {
      return {
        matches: [],
        providerAvailable: true,
        message: "No products could be identified in this photo.",
      };
    }

    const category = await this.repos.vendor.findCategoryBySlug(
      classification.categorySlug,
    );
    if (!category) {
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
      categoryId: category.id,
      limit: 40,
    });
    const nearby = vendors.filter((vendor) => {
      const distance = haversineDistanceMeters(
        input.lat,
        input.lng,
        Number(vendor.latitude),
        Number(vendor.longitude),
      );
      return distance <= input.radiusMeters;
    });

    if (nearby.length === 0) {
      return {
        matches: [],
        providerAvailable: true,
        message: "No nearby in-stock products matched the identified item.",
      };
    }

    const vendorIds = nearby.map((vendor) => vendor.id);
    const [products, sponsoredVendorIds] = await Promise.all([
      this.repos.catalog.listAvailableProductsByVendorIds(vendorIds),
      this.repos.vendor.listActiveSponsoredVendorIds(vendorIds),
    ]);
    const vendorById = new Map(nearby.map((vendor) => [vendor.id, vendor]));

    const hits: VisualSearchHit[] = [];
    for (const row of products) {
      const kind = productMatchKind(
        row.product.name,
        row.product.subtitle,
        classification.query,
        classification.labels,
      );
      if (!kind) continue;
      const vendor = vendorById.get(row.product.vendorId);
      if (!vendor) continue;
      hits.push({
        productId: row.product.id,
        vendorId: vendor.id,
        name: row.product.name,
        imageUrl: row.product.imageUrl,
        isSponsored: sponsoredVendorIds.has(vendor.id) || vendor.isSponsored,
        exact: kind === "exact",
        distanceMeters: haversineDistanceMeters(
          input.lat,
          input.lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        ),
      });
    }

    const ranked = rankVisualSearchHits(hits);
    return {
      matches: ranked.map((hit) => ({
        productId: hit.productId,
        vendorId: hit.vendorId,
        name: hit.name,
        confidence: hit.exact ? 0.95 : 0.7,
        imageUrl: hit.imageUrl,
        isSponsored: hit.isSponsored,
      })),
      providerAvailable: true,
      message:
        ranked.length > 0
          ? "Nearby in-stock products matching this photo."
          : "No nearby in-stock products matched the identified item.",
    };
  }
}
