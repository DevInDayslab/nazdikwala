import type { Repositories } from "../repositories/index.js";
import { boundingBox } from "../repositories/vendor.repository.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import { isVendorOpenForCustomersNow } from "../utils/operating-hours.js";
import { isTestVendorName } from "../utils/test-vendors.js";
import { serializeVendorSummary } from "../utils/serializers.js";
import type { AdsService } from "./ads.service.js";
import {
  relevanceScore,
  resolveDiscoveryRadius,
} from "./discovery.service.js";
import type { SubscriptionService } from "./subscription.service.js";

export type FeedType = "all" | "shops" | "products" | "food" | "services";

type FeedInput = {
  lat: number;
  lng: number;
  radiusMeters: number;
  type: FeedType;
  limit: number;
  cursor?: string;
  userId?: string;
};

/** One sponsored card after this many organic ones. */
export const SPONSORED_EVERY = 6;

const FOOD_CATEGORY = /food|restaurant|cafe|café|bakery|sweet|snack|kitchen/i;

type Ranked = { kind: "shop" | "product"; id: string; score: number };

/** Products: 0.3 discount + 0.4 proximity + 0.3 rating, each 0-1. */
export function productScore(input: {
  discountPct: number;
  distanceMeters: number;
  radiusMeters: number;
  ratingAverage: number;
}) {
  // 50% off is as good as a discount gets here.
  const discount = Math.min(Math.max(input.discountPct / 50, 0), 1);
  const proximity =
    input.radiusMeters > 0
      ? Math.min(Math.max(1 - input.distanceMeters / input.radiusMeters, 0), 1)
      : 0;
  const rating = Math.min(Math.max(input.ratingAverage / 5, 0), 1);
  return 0.3 * discount + 0.4 * proximity + 0.3 * rating;
}

/** Highest score first; equal scores break on id so a cursor is stable. */
export function compareRanked(a: Ranked, b: Ranked) {
  if (a.score !== b.score) return b.score - a.score;
  return a.id < b.id ? -1 : a.id > b.id ? 1 : 0;
}

export function encodeFeedCursor(item: Ranked) {
  return Buffer.from(`${item.score.toFixed(9)}|${item.id}`).toString("base64url");
}

export function decodeFeedCursor(cursor?: string) {
  if (!cursor) return null;
  try {
    const [score, ...rest] = Buffer.from(cursor, "base64url")
      .toString()
      .split("|");
    const id = rest.join("|");
    const parsed = Number(score);
    return Number.isFinite(parsed) && id ? { score: parsed, id } : null;
  } catch {
    return null;
  }
}

/** Items strictly after the cursor in feed order. */
export function afterCursor<T extends Ranked>(
  items: T[],
  cursor: { score: number; id: string } | null,
) {
  if (!cursor) return items;
  return items.filter((item) => {
    const score = Number(item.score.toFixed(9));
    return (
      score < cursor.score || (score === cursor.score && item.id > cursor.id)
    );
  });
}

/**
 * Puts one sponsored card after every [every] organic items, never two in a
 * row. With no sponsored cards it returns the organic items untouched.
 */
export function injectSponsored<T, S>(
  organic: T[],
  sponsored: S[],
  every = SPONSORED_EVERY,
): Array<T | S> {
  if (sponsored.length === 0) return organic;
  const out: Array<T | S> = [];
  let next = 0;
  organic.forEach((item, index) => {
    out.push(item);
    if ((index + 1) % every === 0) {
      out.push(sponsored[next % sponsored.length]!);
      next += 1;
    }
  });
  return out;
}

export class FeedService {
  constructor(
    private readonly repos: Repositories,
    private readonly subscription: SubscriptionService,
    private readonly ads: AdsService,
  ) {}

  async feed(input: FeedInput) {
    const user = input.userId
      ? await this.subscription
          .syncEntitlement(input.userId)
          .then(() => this.repos.user.getById(input.userId!))
      : null;
    // Free users stay within their locality; going further is a premium step.
    const radiusMeters = resolveDiscoveryRadius({
      surface: "home",
      radiusMeters: input.radiusMeters,
      isPremium: user?.isPremium === true,
    });
    const bbox = boundingBox(input.lat, input.lng, radiusMeters);
    const categories = await this.repos.vendor.listCategories();
    const foodCategoryIds = new Set(
      categories.filter((c) => FOOD_CATEGORY.test(c.name)).map((c) => c.id),
    );

    const candidates = await this.repos.vendor.discoverCandidates({
      ...bbox,
      lat: input.lat,
      lng: input.lng,
      limit: 500,
      vendorKind: input.type === "services" ? "SERVICE_PROVIDER" : undefined,
      excludeTestVendors: true,
    });
    const ids = candidates.map((v) => v.id);
    const hoursRows = await this.repos.vendor.listOperatingHours(ids);
    const hoursByVendor = new Map<string, typeof hoursRows>();
    for (const row of hoursRows) {
      const list = hoursByVendor.get(row.vendorId) ?? [];
      list.push(row);
      hoursByVendor.set(row.vendorId, list);
    }

    const eligible = candidates
      .map((vendor) => ({
        vendor,
        distanceMeters: haversineDistanceMeters(
          input.lat,
          input.lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        ),
      }))
      .filter(
        (e) =>
          e.distanceMeters <= radiusMeters &&
          !isTestVendorName(e.vendor.name) &&
          isVendorOpenForCustomersNow(
            e.vendor.operationalStatus,
            (hoursByVendor.get(e.vendor.id) ?? []) as never,
            { openTime: e.vendor.openTime, closeTime: e.vendor.closeTime },
          ),
      )
      .filter(
        (e) =>
          input.type !== "food" ||
          (e.vendor.categoryId != null &&
            foodCategoryIds.has(e.vendor.categoryId)),
      );

    const maxOrders = Math.max(
      0,
      ...eligible.map((e) => e.vendor.completedOrdersCount ?? 0),
    );
    const ranked: Ranked[] = [];
    const byVendor = new Map(eligible.map((e) => [e.vendor.id, e]));

    if (input.type !== "products") {
      for (const e of eligible) {
        ranked.push({
          kind: "shop",
          id: e.vendor.id,
          score: relevanceScore({
            ratingAverage: Number(e.vendor.ratingAverage),
            distanceMeters: e.distanceMeters,
            radiusMeters,
            completedOrders: e.vendor.completedOrdersCount ?? 0,
            maxCompletedOrders: maxOrders,
          }),
        });
      }
    }

    const productRows =
      input.type === "all" || input.type === "products"
        ? await this.repos.product.listAvailableForVendors(
            [...byVendor.keys()],
            1000,
          )
        : [];
    const productById = new Map(productRows.map((p) => [p.id, p]));
    for (const product of productRows) {
      const owner = byVendor.get(product.vendorId);
      if (!owner) continue;
      const price = Number(product.price);
      const mrp = Number(product.mrp);
      const discountPct = mrp > 0 && mrp > price ? ((mrp - price) / mrp) * 100 : 0;
      ranked.push({
        kind: "product",
        id: product.id,
        score: productScore({
          discountPct,
          distanceMeters: owner.distanceMeters,
          radiusMeters,
          ratingAverage: Number(owner.vendor.ratingAverage),
        }),
      });
    }

    ranked.sort(compareRanked);
    const rest = afterCursor(ranked, decodeFeedCursor(input.cursor));
    const page = rest.slice(0, input.limit);
    const nextCursor =
      rest.length > page.length && page.length > 0
        ? encodeFeedCursor(page[page.length - 1]!)
        : undefined;

    const organicItems = page.map((item) => {
      if (item.kind === "shop") {
        const e = byVendor.get(item.id)!;
        return {
          type: "shop" as const,
          id: item.id,
          score: item.score,
          isSponsored: false,
          shop: serializeVendorSummary(e.vendor, {
            lat: input.lat,
            lng: input.lng,
            isOpenNow: true,
          }),
        };
      }
      const product = productById.get(item.id)!;
      const owner = byVendor.get(product.vendorId)!;
      return {
        type: "product" as const,
        id: item.id,
        score: item.score,
        isSponsored: false,
        product: {
          id: product.id,
          name: product.name,
          priceMinor: Math.round(Number(product.price) * 100),
          mrpMinor: Math.round(Number(product.mrp) * 100),
          imageUrl: toPublicMediaUrl(product.imageUrl),
        },
        shop: serializeVendorSummary(owner.vendor, {
          lat: input.lat,
          lng: input.lng,
          isOpenNow: true,
        }),
      };
    });

    // Paid cards, only of the kind the chip asks for, and never a shop that
    // is already on this page. No campaigns means no injection.
    const shown = new Set(
      organicItems.map((i) => (i.type === "shop" ? i.id : i.shop.id)),
    );
    const placements = await this.ads
      .getSearchPlacements({ lat: input.lat, lng: input.lng, limit: 2 })
      .then((r) => r.data)
      .catch(() => []);
    const sponsored = placements
      .filter((ad) => {
        if (shown.has(ad.vendorId)) return false;
        if (input.type === "shops" || input.type === "services") {
          return ad.adType === "SPONSORED_VENDOR";
        }
        if (input.type === "products") return ad.adType === "SPONSORED_PRODUCT";
        return input.type === "all" || ad.adType === "SPONSORED_VENDOR";
      })
      .map((ad) => ({
        type: "sponsored" as const,
        id: ad.id,
        isSponsored: true as const,
        label: "Sponsored",
        ad,
      }));

    return {
      items: injectSponsored(organicItems, sponsored),
      nextCursor,
    };
  }
}
