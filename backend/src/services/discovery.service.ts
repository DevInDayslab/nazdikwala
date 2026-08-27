import type { Repositories } from "../repositories/index.js";
import { boundingBox } from "../repositories/vendor.repository.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { notFound, forbidden } from "../utils/errors.js";
import {
  isVendorOpenNow,
  type OperatingHoursEntry,
} from "../utils/operating-hours.js";
import {
  serializeProductSummary,
  serializeVendorDetail,
  serializeVendorSummary,
} from "../utils/serializers.js";

type DiscoverInput = {
  lat: number;
  lng: number;
  radiusMeters: number;
  query?: string;
  category?: string;
  vendorKind?: "SHOP" | "SERVICE_PROVIDER";
  openNow?: boolean;
  lateNight?: boolean;
  minRating?: number;
  sortBy?: "nearby" | "topRated";
  limit: number;
  cursor?: string;
  userId?: string;
};

type VendorWithDistance = {
  vendor: Awaited<ReturnType<Repositories["vendor"]["discoverCandidates"]>>[number];
  distanceMeters: number;
  isFavorite: boolean;
  isOpenNow: boolean;
};

const integrationTestVendorNamePattern = /^Integration Shop \d+$/;

function isIntegrationTestVendor(name: string) {
  return integrationTestVendorNamePattern.test(name.trim());
}

export class DiscoveryService {
  constructor(private readonly repos: Repositories) {}

  private async resolveCategoryId(category?: string) {
    if (!category) {
      return undefined;
    }

    const bySlug = await this.repos.vendor.findCategoryBySlug(category);
    if (bySlug) {
      return bySlug.id;
    }

    const byId = await this.repos.vendor.findCategoryById(category);
    return byId?.id;
  }

  private groupOperatingHours(
    rows: Awaited<ReturnType<Repositories["vendor"]["listOperatingHours"]>>,
  ) {
    const grouped = new Map<string, OperatingHoursEntry[]>();
    for (const row of rows) {
      const entries = grouped.get(row.vendorId) ?? [];
      entries.push({
        dayOfWeek: row.dayOfWeek,
        opensAt: row.opensAt,
        closesAt: row.closesAt,
        isClosed: row.isClosed,
      });
      grouped.set(row.vendorId, entries);
    }
    return grouped;
  }

  private isVendorOpen(
    vendor: VendorWithDistance["vendor"],
    hoursByVendor: Map<string, OperatingHoursEntry[]>,
  ) {
    if (vendor.operationalStatus === "CLOSED") {
      return false;
    }

    const hours = hoursByVendor.get(vendor.id) ?? [];
    return isVendorOpenNow(hours, {
      openTime: vendor.openTime,
      closeTime: vendor.closeTime,
    });
  }

  private rankVendors(
    entries: VendorWithDistance[],
    sortBy: "nearby" | "topRated",
  ) {
    return [...entries].sort((a, b) => {
      if (a.isFavorite !== b.isFavorite) {
        return a.isFavorite ? -1 : 1;
      }
      if (a.vendor.isSponsored !== b.vendor.isSponsored) {
        return a.vendor.isSponsored ? -1 : 1;
      }
      if (sortBy === "topRated") {
        const ratingDiff =
          Number(b.vendor.ratingAverage) - Number(a.vendor.ratingAverage);
        if (ratingDiff !== 0) {
          return ratingDiff;
        }
      }
      return a.distanceMeters - b.distanceMeters;
    });
  }

  async discover(input: DiscoverInput) {
    const categoryId = await this.resolveCategoryId(input.category);
    const bbox = boundingBox(input.lat, input.lng, input.radiusMeters);

    const candidates = await this.repos.vendor.discoverCandidates({
      ...bbox,
      categoryId,
      vendorKind: input.vendorKind,
      lateNight: input.lateNight,
      minRating: input.minRating,
      query: input.query,
    });

    const favoriteIds = input.userId
      ? await this.repos.vendor.listFavoriteVendorIds(input.userId)
      : new Set<string>();

    const hoursByVendor = this.groupOperatingHours(
      await this.repos.vendor.listOperatingHours(
        candidates.map((vendor) => vendor.id),
      ),
    );

    const categories = await this.repos.vendor.listCategories();
    const categoryById = new Map(categories.map((c) => [c.id, c.name]));

    let filtered: VendorWithDistance[] = candidates
      .map((vendor) => ({
        vendor,
        distanceMeters: haversineDistanceMeters(
          input.lat,
          input.lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        ),
        isFavorite: favoriteIds.has(vendor.id),
        isOpenNow: false,
      }))
      .filter((entry) => entry.distanceMeters <= input.radiusMeters)
      .map((entry) => ({
        ...entry,
        isOpenNow: this.isVendorOpen(entry.vendor, hoursByVendor),
      }));

    if (
      filtered.length === 0 &&
      process.env.API_ENV !== "production" &&
      candidates.length > 0
    ) {
      filtered = candidates
        .map((vendor) => ({
          vendor,
          distanceMeters: haversineDistanceMeters(
            input.lat,
            input.lng,
            Number(vendor.latitude),
            Number(vendor.longitude),
          ),
          isFavorite: favoriteIds.has(vendor.id),
          isOpenNow: this.isVendorOpen(vendor, hoursByVendor),
        }))
        .sort((a, b) => a.distanceMeters - b.distanceMeters);
    }

    if (input.openNow) {
      filtered = filtered.filter((entry) => entry.isOpenNow);
    }

    if (process.env.API_ENV !== "production") {
      filtered = filtered.filter(
        (entry) => !isIntegrationTestVendor(entry.vendor.name),
      );
    }

    const sortBy = input.sortBy ?? "nearby";
    filtered = this.rankVendors(filtered, sortBy);

    const assembled = this.assembleTenSellerFeed(filtered, input.limit);
    const offset = input.cursor ? Number.parseInt(input.cursor, 10) || 0 : 0;
    const page = assembled.vendors.slice(offset, offset + input.limit);
    const nextOffset = offset + page.length;
    const nextCursor =
      nextOffset < assembled.vendors.length ? String(nextOffset) : undefined;

    const sponsored = assembled.sponsored.map((entry) =>
      serializeVendorSummary(entry.vendor, {
        lat: input.lat,
        lng: input.lng,
        categoryName: entry.vendor.categoryId
          ? categoryById.get(entry.vendor.categoryId)
          : undefined,
        isOpenNow: entry.isOpenNow,
        isFavorite: entry.isFavorite,
      }),
    );

    const vendors = page.map((entry) =>
      serializeVendorSummary(entry.vendor, {
        lat: input.lat,
        lng: input.lng,
        categoryName: entry.vendor.categoryId
          ? categoryById.get(entry.vendor.categoryId)
          : undefined,
        isOpenNow: entry.isOpenNow,
        isFavorite: entry.isFavorite,
      }),
    );

    return {
      sponsored,
      vendors,
      nextCursor,
      total: assembled.vendors.length,
    };
  }

  private assembleTenSellerFeed(
    entries: VendorWithDistance[],
    limit: number,
  ) {
    const favorites = entries.filter((entry) => entry.isFavorite).slice(0, 3);
    const favoriteIds = new Set(favorites.map((entry) => entry.vendor.id));

    const sponsored = entries
      .filter(
        (entry) =>
          entry.vendor.isSponsored && !favoriteIds.has(entry.vendor.id),
      )
      .slice(0, 3);
    const sponsoredIds = new Set(sponsored.map((entry) => entry.vendor.id));

    const organic = entries
      .filter(
        (entry) =>
          !favoriteIds.has(entry.vendor.id) &&
          !sponsoredIds.has(entry.vendor.id),
      )
      .slice(0, 3);

    const usedIds = new Set<string>([
      ...favoriteIds,
      ...sponsoredIds,
      ...organic.map((entry) => entry.vendor.id),
    ]);

    const remainder = entries.filter((entry) => !usedIds.has(entry.vendor.id));
    const vendors = [...favorites, ...sponsored, ...organic, ...remainder].slice(
      0,
      Math.max(limit, 10),
    );

    return { vendors, sponsored };
  }

  async getVendor(vendorId: string, lat?: number, lng?: number) {
    const vendor = await this.repos.vendor.findVerifiedById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const categories = await this.repos.vendor.listCategories();
    const categoryName = categories.find((c) => c.id === vendor.categoryId)?.name;
    const hours = await this.repos.vendor.getOperatingHours(vendorId);
    const isOpenNow = this.isVendorOpen(
      vendor,
      this.groupOperatingHours(hours),
    );

    return serializeVendorDetail(vendor, {
      lat,
      lng,
      categoryName,
      isOpenNow,
      operatingHours: hours.map((row) => ({
        dayOfWeek: row.dayOfWeek,
        opensAt: row.opensAt,
        closesAt: row.closesAt,
        isClosed: row.isClosed,
      })),
    });
  }

  async getVendorByCode(nazdikwalaId: string, lat?: number, lng?: number) {
    const vendor = await this.repos.vendor.findVerifiedByNazdikwalaId(
      nazdikwalaId,
    );
    if (!vendor) throw notFound("Vendor not found");
    return this.getVendor(vendor.id, lat, lng);
  }

  async getVendorProducts(vendorId: string) {
    const vendor = await this.repos.vendor.findVerifiedById(vendorId);
    if (!vendor) throw notFound("Vendor not found");
    if (vendor.vendorKind !== "SHOP") {
      throw forbidden("This vendor does not offer products");
    }

    const products = await this.repos.catalog.listAvailableProductsByVendor(
      vendorId,
    );
    return products.map((row) =>
      serializeProductSummary(row.product, { inventory: row.inventory }),
    );
  }

  async search(
    query: string,
    limit = 20,
    lat?: number,
    lng?: number,
  ) {
    const productRows = await this.repos.vendor.searchProducts(query, limit);
    const vendorRows = await this.repos.vendor.searchVendors(query, limit);

    const categories = await this.repos.vendor.listCategories();
    const categoryById = new Map(categories.map((c) => [c.id, c.name]));

    const products = productRows.map((row) => ({
      product: serializeProductSummary(row.product),
      vendor: serializeVendorSummary(row.vendor, {
        lat,
        lng,
        categoryName: row.vendor.categoryId
          ? categoryById.get(row.vendor.categoryId)
          : undefined,
      }),
    }));

    const vendors = vendorRows
      .filter(
        (vendor) =>
          process.env.API_ENV === "production" ||
          !isIntegrationTestVendor(vendor.name),
      )
      .map((vendor) =>
        serializeVendorSummary(vendor, {
          lat,
          lng,
          categoryName: vendor.categoryId
            ? categoryById.get(vendor.categoryId)
            : undefined,
        }),
      );

    return { products, vendors };
  }

  async listCategories(vendorKind?: "SHOP" | "SERVICE_PROVIDER") {
    const categories = await this.repos.vendor.listCategories(vendorKind);
    return categories.map((category) => ({
      id: category.id,
      name: category.name,
      slug: category.slug,
      description: category.description,
      icon: category.icon,
      imageUrl: category.imageUrl,
      parentId: category.parentId,
      vendorKind: category.vendorKind,
    }));
  }
}
