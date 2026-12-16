import type { Repositories } from "../repositories/index.js";
import { boundingBox } from "../repositories/vendor.repository.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { isLateNightVendor } from "../repositories/vendor.repository.js";
import { notFound, forbidden } from "../utils/errors.js";
import {
  isVendorOpenForCustomersNow,
  type OperatingHoursEntry,
} from "../utils/operating-hours.js";
import { isTestVendorName, vendorNameMatchesQuery } from "../utils/test-vendors.js";
import {
  serializeProductSummary,
  serializeVendorDetail,
  serializeVendorSummary,
} from "../utils/serializers.js";
import type { SubscriptionService } from "./subscription.service.js";

type DiscoverySurface = "home" | "search";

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
  sortBy?: "nearby" | "topRated" | "relevance";
  surface?: DiscoverySurface;
  limit: number;
  cursor?: string;
  userId?: string;
};

export const PREMIUM_DEFAULT_RADIUS_METERS = 25000;
export const SEARCH_LOCALITY_RADIUS_METERS = 1000;
export const SEARCH_FREE_SHOP_LIMIT = 10;

export function isSearchDiscovery(input: {
  surface?: DiscoverySurface;
  query?: string;
}) {
  return input.surface === "search" || Boolean(input.query?.trim());
}

export function resolveDiscoveryRadius(input: {
  surface?: DiscoverySurface;
  radiusMeters: number;
  isPremium: boolean;
  query?: string;
}) {
  if (!input.isPremium) {
    return Math.min(input.radiusMeters, SEARCH_LOCALITY_RADIUS_METERS);
  }
  return input.radiusMeters;
}

export function isAllowedSearchProductShop(input: {
  vendorId: string;
  distanceMeters: number;
  radiusMeters: number;
  isPremium: boolean;
  allowedVendorIds: Set<string>;
}) {
  if (input.distanceMeters > input.radiusMeters) {
    return false;
  }
  if (!input.isPremium) {
    return input.allowedVendorIds.has(input.vendorId);
  }
  return true;
}

export function pageSearchSurfaceVendors<T extends { distanceMeters: number }>(
  entries: T[],
  options: { isPremium: boolean; limit: number; cursor?: string },
) {
  const total = entries.length;
  if (!options.isPremium) {
    const nearest = [...entries].sort(
      (a, b) => a.distanceMeters - b.distanceMeters,
    );
    return {
      vendors: nearest.slice(0, SEARCH_FREE_SHOP_LIMIT),
      total,
      nextCursor: undefined as string | undefined,
    };
  }

  const offset = options.cursor ? Number.parseInt(options.cursor, 10) || 0 : 0;
  const page = entries.slice(offset, offset + options.limit);
  const nextOffset = offset + page.length;
  return {
    vendors: page,
    total,
    nextCursor:
      nextOffset < entries.length ? String(nextOffset) : undefined,
  };
}

/** ponytail: rank in memory on a nearby pool; 500 covers a dense city tile without another DB round. */
function discoveryCandidateLimit(pageLimit: number) {
  return Math.min(Math.max(pageLimit * 8, 200), 500);
}

/** Typed search is match-first, not a nearby scrape. 40 closest hits is enough for the dropdown. */
function searchHitLimit(pageLimit: number) {
  return Math.min(Math.max(pageLimit, 10), 40);
}

/**
 * Organic ranking: 0.5 rating + 0.3 proximity + 0.2 order history, each
 * scaled to 0-1. Order history is completed orders against the busiest shop
 * in the result set, until there is a better recency signal.
 */
export function relevanceScore(input: {
  ratingAverage: number;
  distanceMeters: number;
  radiusMeters: number;
  completedOrders: number;
  maxCompletedOrders: number;
}) {
  const rating = Math.min(Math.max(input.ratingAverage / 5, 0), 1);
  const proximity =
    input.radiusMeters > 0
      ? Math.min(Math.max(1 - input.distanceMeters / input.radiusMeters, 0), 1)
      : 0;
  const history =
    input.maxCompletedOrders > 0
      ? Math.min(input.completedOrders / input.maxCompletedOrders, 1)
      : 0;
  return 0.5 * rating + 0.3 * proximity + 0.2 * history;
}

export function rankSearchVendors<
  T extends { vendor: { name: string }; distanceMeters: number },
>(entries: T[], query: string) {
  const q = query.trim().toLowerCase();
  const nameScore = (name: string) => {
    const n = name.trim().toLowerCase();
    if (n === q) return 0;
    if (n.startsWith(q)) return 1;
    if (n.includes(q)) return 2;
    return 3;
  };

  return [...entries].sort((a, b) => {
    const scoreDiff = nameScore(a.vendor.name) - nameScore(b.vendor.name);
    if (scoreDiff !== 0) {
      return scoreDiff;
    }
    return a.distanceMeters - b.distanceMeters;
  });
}

type VendorWithDistance = {
  vendor: Awaited<ReturnType<Repositories["vendor"]["discoverCandidates"]>>[number];
  distanceMeters: number;
  isFavorite: boolean;
  isOpenNow: boolean;
};

export class DiscoveryService {
  constructor(
    private readonly repos: Repositories,
    private readonly subscription: SubscriptionService,
  ) {}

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
    return isVendorOpenForCustomersNow(
      vendor.operationalStatus,
      hoursByVendor.get(vendor.id) ?? [],
      { openTime: vendor.openTime, closeTime: vendor.closeTime },
    );
  }

  private rankVendors(
    entries: VendorWithDistance[],
    sortBy: "nearby" | "topRated" | "relevance",
    radiusMeters: number,
  ) {
    const maxCompletedOrders = Math.max(
      0,
      ...entries.map((entry) => entry.vendor.completedOrdersCount ?? 0),
    );
    const score = (entry: VendorWithDistance) =>
      relevanceScore({
        ratingAverage: Number(entry.vendor.ratingAverage),
        distanceMeters: entry.distanceMeters,
        radiusMeters,
        completedOrders: entry.vendor.completedOrdersCount ?? 0,
        maxCompletedOrders,
      });
    return [...entries].sort((a, b) => {
      if (a.isFavorite !== b.isFavorite) {
        return a.isFavorite ? -1 : 1;
      }
      if (a.vendor.isSponsored !== b.vendor.isSponsored) {
        return a.vendor.isSponsored ? -1 : 1;
      }
      if (sortBy === "relevance") {
        const diff = score(b) - score(a);
        if (Math.abs(diff) > 1e-9) return diff;
        return a.distanceMeters - b.distanceMeters;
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
    const searchQuery = input.query?.trim();
    if (searchQuery) {
      return this.discoverByQuery(input, searchQuery);
    }

    const [user, categoryId, categories, favoriteIds] = await Promise.all([
      input.userId
        ? this.subscription.syncEntitlement(input.userId).then(() =>
            this.repos.user.getById(input.userId!),
          )
        : Promise.resolve(null),
      this.resolveCategoryId(input.category),
      this.repos.vendor.listCategories(),
      input.userId
        ? this.repos.vendor.listFavoriteVendorIds(input.userId)
        : Promise.resolve(new Set<string>()),
    ]);
    const isPremium = user?.isPremium === true;
    const isSearchSurface = isSearchDiscovery({
      surface: input.surface,
      query: input.query,
    });
    const radiusMeters = resolveDiscoveryRadius({
      surface: input.surface,
      radiusMeters: input.radiusMeters,
      isPremium,
      query: input.query,
    });
    const bbox = boundingBox(input.lat, input.lng, radiusMeters);
    const categoryById = new Map(categories.map((c) => [c.id, c.name]));

    const nearbyCandidates = await this.repos.vendor.discoverCandidates({
      ...bbox,
      lat: input.lat,
      lng: input.lng,
      limit: discoveryCandidateLimit(input.limit),
      categoryId,
      vendorKind: input.vendorKind,
      lateNight: input.lateNight,
      minRating: input.minRating,
      query: undefined,
      excludeTestVendors: true,
    });

    const candidates = await this.mergeOwnedVendorsForLocalDiscovery(
      nearbyCandidates,
      {
        categoryId,
        vendorKind: input.vendorKind,
        lateNight: input.lateNight,
        minRating: input.minRating,
        query: undefined,
      },
    );

    const candidateIds = candidates.map((vendor) => vendor.id);
    const [hoursRows, sponsoredVendorIds] = await Promise.all([
      this.repos.vendor.listOperatingHours(candidateIds),
      this.repos.vendor.listActiveSponsoredVendorIds(candidateIds),
    ]);
    const hoursByVendor = this.groupOperatingHours(hoursRows);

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
      .filter(
        (entry) =>
          entry.distanceMeters <= radiusMeters ||
          (!isSearchSurface && this.keepOwnedVendorOutsideRadius(entry.vendor)),
      )
      .map((entry) => ({
        ...entry,
        isOpenNow: this.isVendorOpen(entry.vendor, hoursByVendor),
      }));

    if (
      !isSearchSurface &&
      filtered.length === 0 &&
      process.env.API_ENV !== "production" &&
      process.env.ALLOW_OUTSIDE_RADIUS_FALLBACK === "true" &&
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

    filtered = filtered.filter(
      (entry) => !isTestVendorName(entry.vendor.name),
    );

    const sortBy = input.sortBy ?? "relevance";
    if (isSearchSurface && !isPremium) {
      filtered = [...filtered].sort(
        (a, b) => a.distanceMeters - b.distanceMeters,
      );
    } else {
      filtered = this.rankVendors(filtered, sortBy, radiusMeters);
      filtered = this.preferOwnedVendorsInLocalDiscovery(filtered);
    }

    const searchPage = isSearchSurface
      ? pageSearchSurfaceVendors(filtered, {
          isPremium,
          limit: input.limit,
          cursor: input.cursor,
        })
      : null;
    const assembled = isSearchSurface
      ? {
          vendors: searchPage!.vendors,
          sponsored: (isPremium ? filtered : searchPage!.vendors)
            .filter((entry) => sponsoredVendorIds.has(entry.vendor.id))
            .slice(0, isPremium ? 6 : 3),
        }
      : assembleTenSellerFeed(
          filtered,
          input.limit,
          isPremium,
          sponsoredVendorIds,
        );
    const offset = input.cursor ? Number.parseInt(input.cursor, 10) || 0 : 0;
    const page = searchPage
      ? searchPage.vendors
      : assembled.vendors.slice(offset, offset + input.limit);
    const nextOffset = offset + page.length;
    const nextCursor = searchPage
      ? searchPage.nextCursor
      : nextOffset < assembled.vendors.length
        ? String(nextOffset)
        : undefined;

    const serializeOptions = (entry: VendorWithDistance) => ({
      lat: input.lat,
      lng: input.lng,
      categoryName: entry.vendor.categoryId
        ? categoryById.get(entry.vendor.categoryId)
        : undefined,
      isOpenNow: entry.isOpenNow,
      isFavorite: entry.isFavorite,
    });

    return {
      sponsored: assembled.sponsored.map((entry) =>
        serializeVendorSummary(entry.vendor, serializeOptions(entry)),
      ),
      vendors: page.map((entry) =>
        serializeVendorSummary(entry.vendor, serializeOptions(entry)),
      ),
      nextCursor,
      total: searchPage ? searchPage.total : assembled.vendors.length,
    };
  }

  private async discoverByQuery(input: DiscoverInput, searchQuery: string) {
    const isSearchSurface = isSearchDiscovery({
      surface: input.surface,
      query: searchQuery,
    });
    const categoryId = input.category
      ? await this.resolveCategoryId(input.category)
      : undefined;
    const hitLimit = searchHitLimit(input.limit);
    const geo = {
      lat: input.lat,
      lng: input.lng,
      categoryId,
      vendorKind: input.vendorKind,
      lateNight: input.lateNight,
      minRating: input.minRating,
    };

    const [user, categories, favoriteIds, vendorRows, productRows] =
      await Promise.all([
        input.userId
          ? this.subscription.syncEntitlement(input.userId).then(() =>
              this.repos.user.getById(input.userId!),
            )
          : Promise.resolve(null),
        this.repos.vendor.listCategories(),
        input.userId
          ? this.repos.vendor.listFavoriteVendorIds(input.userId)
          : Promise.resolve(new Set<string>()),
        this.repos.vendor.searchVendors(searchQuery, hitLimit, geo),
        this.repos.vendor.searchProducts(searchQuery, hitLimit, geo),
      ]);
    const isPremium = user?.isPremium === true;
    const radiusMeters = resolveDiscoveryRadius({
      surface: input.surface,
      radiusMeters: input.radiusMeters,
      isPremium,
      query: searchQuery,
    });
    const categoryById = new Map(categories.map((c) => [c.id, c.name]));

    const toEntry = (
      vendor: VendorWithDistance["vendor"],
    ): VendorWithDistance => ({
      vendor,
      distanceMeters: haversineDistanceMeters(
        input.lat,
        input.lng,
        Number(vendor.latitude),
        Number(vendor.longitude),
      ),
      isFavorite: favoriteIds.has(vendor.id),
      isOpenNow: false,
    });

    const byId = new Map<string, VendorWithDistance>();
    for (const vendor of vendorRows) {
      if (!isTestVendorName(vendor.name)) {
        byId.set(vendor.id, toEntry(vendor));
      }
    }
    for (const row of productRows) {
      if (!isTestVendorName(row.vendor.name) && !byId.has(row.vendor.id)) {
        byId.set(row.vendor.id, toEntry(row.vendor));
      }
    }

    const hoursByVendor = this.groupOperatingHours(
      await this.repos.vendor.listOperatingHours([...byId.keys()]),
    );
    for (const entry of byId.values()) {
      entry.isOpenNow = this.isVendorOpen(entry.vendor, hoursByVendor);
    }

    let filtered = rankSearchVendors([...byId.values()], searchQuery).filter(
      (entry) => entry.distanceMeters <= radiusMeters,
    );
    if (input.openNow) {
      filtered = filtered.filter((entry) => entry.isOpenNow);
    }
    if (!(isSearchSurface && !isPremium)) {
      filtered = this.preferOwnedVendorsInLocalDiscovery(filtered);
    }

    const searchPage = pageSearchSurfaceVendors(filtered, {
      isPremium,
      limit: input.limit,
      cursor: input.cursor,
    });
    const page = searchPage.vendors;
    const allowedVendorIds = new Set(page.map((entry) => entry.vendor.id));

    const serializeOptions = (entry: VendorWithDistance) => ({
      lat: input.lat,
      lng: input.lng,
      categoryName: entry.vendor.categoryId
        ? categoryById.get(entry.vendor.categoryId)
        : undefined,
      isOpenNow: entry.isOpenNow,
      isFavorite: entry.isFavorite,
    });

    return {
      sponsored: [] as ReturnType<typeof serializeVendorSummary>[],
      vendors: page.map((entry) =>
        serializeVendorSummary(entry.vendor, serializeOptions(entry)),
      ),
      products: productRows
        .filter((row) => !isTestVendorName(row.vendor.name))
        .filter((row) => {
          const entry = byId.get(row.vendor.id) ?? toEntry(row.vendor);
          return isAllowedSearchProductShop({
            vendorId: row.vendor.id,
            distanceMeters: entry.distanceMeters,
            radiusMeters,
            isPremium,
            allowedVendorIds,
          });
        })
        .slice(0, input.limit)
        .map((row) => {
          const entry = byId.get(row.vendor.id) ?? toEntry(row.vendor);
          return {
            product: serializeProductSummary(row.product),
            vendor: serializeVendorSummary(
              row.vendor,
              serializeOptions(entry),
            ),
          };
        }),
      nextCursor: searchPage.nextCursor,
      total: searchPage.total,
    };
  }

  private keepOwnedVendorOutsideRadius(vendor: VendorWithDistance["vendor"]) {
    return (
      process.env.API_ENV !== "production" &&
      vendor.ownerUserId != null &&
      !isTestVendorName(vendor.name)
    );
  }

  private preferOwnedVendorsInLocalDiscovery(entries: VendorWithDistance[]) {
    if (process.env.API_ENV === "production") {
      return entries;
    }
    const owned = entries.filter(
      (entry) =>
        entry.vendor.ownerUserId != null &&
        !isTestVendorName(entry.vendor.name),
    );
    if (owned.length === 0) {
      return entries;
    }
    const ownedIds = new Set(owned.map((entry) => entry.vendor.id));
    return [...owned, ...entries.filter((entry) => !ownedIds.has(entry.vendor.id))];
  }

  private async mergeOwnedVendorsForLocalDiscovery(
    nearby: VendorWithDistance["vendor"][],
    filters: {
      categoryId?: string;
      vendorKind?: "SHOP" | "SERVICE_PROVIDER";
      lateNight?: boolean;
      minRating?: number;
      query?: string;
    },
  ) {
    const merged = new Map(nearby.map((vendor) => [vendor.id, vendor]));
    const extras: Array<VendorWithDistance["vendor"]> = [];

    if (filters.query?.trim()) {
      extras.push(
        ...(await this.repos.vendor.listVerifiedVendorsByName(
          filters.query,
          100,
        )),
      );
    }

    if (process.env.API_ENV !== "production") {
      extras.push(...(await this.repos.vendor.listVerifiedOwnedVendors(20)));
    }

    for (const vendor of extras) {
      if (isTestVendorName(vendor.name)) continue;
      if (filters.categoryId && vendor.categoryId !== filters.categoryId) continue;
      if (filters.vendorKind && vendor.vendorKind !== filters.vendorKind) continue;
      if (filters.lateNight && !isLateNightVendor(vendor)) continue;
      if (
        filters.minRating != null &&
        Number(vendor.ratingAverage) < filters.minRating
      ) {
        continue;
      }
      if (
        filters.query &&
        !vendorNameMatchesQuery(vendor.name, filters.query) &&
        !(vendor.locality ?? "").toLowerCase().includes(filters.query.trim().toLowerCase()) &&
        !(vendor.city ?? "").toLowerCase().includes(filters.query.trim().toLowerCase())
      ) {
        continue;
      }
      merged.set(vendor.id, vendor);
    }

    return [...merged.values()];
  }

  async getVendor(vendorId: string, lat?: number, lng?: number) {
    const vendor = await this.repos.vendor.findVerifiedById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const [category, hours] = await Promise.all([
      vendor.categoryId
        ? this.repos.vendor.findCategoryById(vendor.categoryId)
        : Promise.resolve(null),
      this.repos.vendor.getOperatingHours(vendorId),
    ]);
    const isOpenNow = this.isVendorOpen(
      vendor,
      this.groupOperatingHours(hours),
    );

    return serializeVendorDetail(vendor, {
      lat,
      lng,
      categoryName: category?.name,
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

  async getVendorProducts(vendorId: string, limit?: number) {
    const vendor = await this.repos.vendor.findVerifiedById(vendorId);
    if (!vendor) throw notFound("Vendor not found");
    if (vendor.vendorKind !== "SHOP") {
      throw forbidden("This vendor does not offer products");
    }

    const products = await this.repos.catalog.listAvailableProductsByVendor(
      vendorId,
      limit,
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
    const hitLimit = searchHitLimit(limit);
    const geo =
      lat != null && lng != null ? { lat, lng } : undefined;

    const [productRows, vendorRows, categories] = await Promise.all([
      this.repos.vendor.searchProducts(query, hitLimit, geo),
      this.repos.vendor.searchVendors(query, hitLimit, geo),
      this.repos.vendor.listCategories(),
    ]);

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
      .filter((vendor) => !isTestVendorName(vendor.name))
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

  async trending(input: {
    lat: number;
    lng: number;
    radiusMeters: number;
  }) {
    const bbox = boundingBox(input.lat, input.lng, input.radiusMeters);
    const candidates = await this.repos.vendor.discoverCandidates({
      ...bbox,
      lat: input.lat,
      lng: input.lng,
      limit: 40,
      excludeTestVendors: true,
    });
    const nearby = candidates
      .map((vendor) => ({
        vendor,
        distanceMeters: haversineDistanceMeters(
          input.lat,
          input.lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        ),
      }))
      .filter((entry) => entry.distanceMeters <= input.radiusMeters)
      .sort((a, b) => a.distanceMeters - b.distanceMeters)
      .slice(0, 12);

    const products = await this.repos.vendor.listProductTitlesByVendorIds(
      nearby.map((entry) => entry.vendor.id),
    );
    const categories = await this.repos.vendor.listCategories();
    const categoryById = new Map(categories.map((row) => [row.id, row.name]));

    const tags: Array<{ label: string; query: string }> = [];
    const seen = new Set<string>();

    const pushTag = (query: string) => {
      const key = query.trim().toLowerCase();
      if (!key || seen.has(key) || tags.length >= 8) {
        return;
      }
      seen.add(key);
      const compact = query.replace(/\s+/g, "");
      tags.push({
        label: compact.startsWith("#") ? compact : `#${compact}`,
        query,
      });
    };

    for (const product of products) {
      pushTag(product.name);
    }
    for (const entry of nearby) {
      const categoryName = entry.vendor.categoryId
        ? categoryById.get(entry.vendor.categoryId)
        : undefined;
      if (typeof categoryName === "string") {
        pushTag(categoryName);
      }
    }

    return { tags };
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

/** Pool 1 favorites (max 3) + Pool 2 sponsored (max 3) + organic fills the rest up to `limit`. */
export function assembleTenSellerFeed(
  entries: VendorWithDistance[],
  limit: number,
  isPremium = false,
  sponsoredVendorIds = new Set<string>(),
) {
  if (isPremium) {
    const sponsored = entries
      .filter((entry) => sponsoredVendorIds.has(entry.vendor.id))
      .slice(0, 6);
    return {
      vendors: entries.slice(0, Math.max(limit, 40)),
      sponsored,
    };
  }

  const favorites = entries.filter((entry) => entry.isFavorite).slice(0, 3);
  const favoriteIds = new Set(favorites.map((entry) => entry.vendor.id));

  const sponsored = entries
    .filter(
      (entry) =>
        sponsoredVendorIds.has(entry.vendor.id) &&
        !favoriteIds.has(entry.vendor.id),
    )
    .slice(0, 3);
  const sponsoredIds = new Set(sponsored.map((entry) => entry.vendor.id));
  const remaining = Math.max(
    0,
    Math.min(limit, SEARCH_FREE_SHOP_LIMIT) -
      favorites.length -
      sponsored.length,
  );

  const organic = entries
    .filter(
      (entry) =>
        !favoriteIds.has(entry.vendor.id) &&
        !sponsoredIds.has(entry.vendor.id),
    )
    .slice(0, remaining);

  return { vendors: [...favorites, ...sponsored, ...organic], sponsored };
}
