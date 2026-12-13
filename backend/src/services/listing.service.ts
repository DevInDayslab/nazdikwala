import type { Repositories } from "../repositories/index.js";
import type { ListingFeedFilter, ListingRow } from "../repositories/listing.repository.js";
import {
  badRequest,
  conflict,
  forbidden,
  notFound,
  tooManyRequests,
  unprocessable,
} from "../utils/errors.js";
import { toPublicMediaUrl } from "../utils/media-url.js";

export const LISTING_CATEGORIES = [
  "Mobiles",
  "Electronics",
  "Furniture",
  "Vehicles",
  "Books & Study",
  "Fashion",
  "Home & Kitchen",
  "Other",
] as const;
export const LISTING_CONDITIONS = ["New", "Like New", "Good", "Fair"] as const;

export const LISTING_LIFETIME_MS = 30 * 24 * 60 * 60 * 1000;
export const MAX_LIVE_LISTINGS = 5;
const POST_COOLDOWN_MS = 60 * 1000;
export const REPORTS_TO_HIDE = 3;

/** Whole words or phrases only, so "glue gun" and "cocktail table" pass. */
const PROHIBITED = [
  "pistol", "revolver", "firearm", "ammunition", "cartridges",
  "cocaine", "heroin", "ganja", "charas", "mdma", "vape", "e-cigarette",
  "liquor", "whisky", "porn", "nude", "escort service", "call girl", "sex toy",
  "fake currency", "fake note", "kidney", "ivory", "tiger skin",
  "double your money", "lottery winner", "advance payment only", "share otp",
];
const PROHIBITED_PATTERN = new RegExp(
  `\\b(${PROHIBITED.map((word) => word.replace(/[-]/g, "\\-")).join("|")})s?\\b`,
  "i",
);

export function findProhibitedTerm(text: string): string | null {
  return PROHIBITED_PATTERN.exec(text)?.[1] ?? null;
}

export type ListingInput = {
  title: string;
  description: string;
  category: (typeof LISTING_CATEGORIES)[number];
  condition: (typeof LISTING_CONDITIONS)[number];
  price: number;
  isFree?: boolean;
  /** Upload asset ids, or (when editing) URLs the listing already has. */
  images: string[];
  locality: string;
  pincode?: string;
  latitude: number;
  longitude: number;
};

export type ListingPatch = Partial<ListingInput> & {
  action?: "sold" | "relist";
};

/** Expiry is computed on read; there is no job that rewrites rows. */
export function effectiveStatus(row: ListingRow) {
  return row.status === "active" && row.expiresAt <= new Date() ? "expired" : row.status;
}

export function serializeListing(row: ListingRow, viewerId?: string, distanceKm?: number | null) {
  const isMine = viewerId === row.sellerId;
  return {
    id: row.id,
    shortCode: row.shortCode,
    sellerId: row.sellerId,
    title: row.title,
    description: row.description,
    category: row.category,
    condition: row.condition,
    price: row.price,
    isFree: row.isFree,
    images: row.images.map((url) => toPublicMediaUrl(url) ?? url),
    locality: row.locality,
    pincode: row.pincode,
    distanceKm: distanceKm == null ? null : Math.round(distanceKm * 10) / 10,
    status: effectiveStatus(row),
    isMine,
    createdAt: row.createdAt.toISOString(),
    expiresAt: row.expiresAt.toISOString(),
    // Exact coordinates are only the owner's business.
    ...(isMine
      ? {
          latitude: row.latitude,
          longitude: row.longitude,
        }
      : {}),
  };
}

export class ListingService {
  constructor(private readonly repos: Repositories) {}

  async feed(filter: ListingFeedFilter) {
    const rows = await this.repos.listing.feed(filter);
    return rows.map((row) => serializeListing(row.listing, filter.viewerId, row.distanceKm));
  }

  private async find(idOrCode: string) {
    const isUuid = /^[0-9a-f]{8}-[0-9a-f-]{27}$/i.test(idOrCode);
    const row = isUuid
      ? await this.repos.listing.findById(idOrCode)
      : await this.repos.listing.findByShortCode(idOrCode);
    if (!row || row.status === "removed") throw notFound("Listing not found");
    return row;
  }

  async get(idOrCode: string, viewerId?: string) {
    const row = await this.find(idOrCode);
    const isMine = viewerId === row.sellerId;
    if (!isMine) {
      if (row.status === "under_review") throw notFound("Listing not found");
      if (viewerId && (await this.repos.listing.isBlockedEitherWay(viewerId, row.sellerId))) {
        throw notFound("Listing not found");
      }
    }
    const seller = await this.repos.user.getById(row.sellerId);
    if (!seller || !seller.isActive) throw notFound("Listing not found");
    return {
      ...serializeListing(row, viewerId),
      seller: {
        id: seller.id,
        name: seller.name?.trim() || "Gloxal user",
        imageUrl: toPublicMediaUrl(seller.profileImageUrl),
        memberSince: seller.createdAt.toISOString(),
        activeCount: await this.repos.listing.countLive(seller.id),
        soldCount: await this.repos.listing.countSold(seller.id),
      },
    };
  }

  async myStatus(userId: string) {
    const user = await this.repos.user.getById(userId);
    return {
      termsAccepted: Boolean(user?.marketplaceTermsAcceptedAt),
      liveCount: await this.repos.listing.countLive(userId),
      maxLive: MAX_LIVE_LISTINGS,
    };
  }

  async acceptTerms(userId: string) {
    await this.repos.listing.acceptTerms(userId);
    return { termsAccepted: true };
  }

  async requireTerms(userId: string) {
    const user = await this.repos.user.getById(userId);
    if (!user?.marketplaceTermsAcceptedAt) {
      throw forbidden("Accept the marketplace guidelines first");
    }
  }

  async listMine(userId: string) {
    const rows = await this.repos.listing.listBySeller(userId);
    return rows.map((row) => serializeListing(row, userId));
  }

  async create(userId: string, input: ListingInput) {
    await this.requireTerms(userId);
    await this.assertRoomForOneMore(userId);
    const last = await this.repos.listing.lastCreatedAt(userId);
    if (last && Date.now() - last.getTime() < POST_COOLDOWN_MS) {
      throw tooManyRequests("Please wait a minute before posting another ad");
    }
    this.assertAllowedText(input.title, input.description);
    const price = input.isFree ? 0 : input.price;
    this.assertPrice(price, input.isFree ?? false);

    const row = await this.repos.listing.create({
      sellerId: userId,
      title: input.title,
      description: input.description,
      category: input.category,
      condition: input.condition,
      price,
      isFree: input.isFree ?? false,
      images: await this.resolveImages(userId, input.images, []),
      locality: input.locality,
      pincode: input.pincode || null,
      latitude: input.latitude,
      longitude: input.longitude,
      expiresAt: new Date(Date.now() + LISTING_LIFETIME_MS),
    });
    return serializeListing(row, userId);
  }

  private async owned(userId: string, id: string) {
    const row = await this.find(id);
    if (row.sellerId !== userId) throw notFound("Listing not found");
    return row;
  }

  async update(userId: string, id: string, patch: ListingPatch) {
    const row = await this.owned(userId, id);
    const { action, images, ...fields } = patch;
    const changes: Parameters<Repositories["listing"]["update"]>[1] = { ...fields };

    if (action && row.status === "under_review") {
      throw conflict("This ad is under review");
    }
    if (action === "sold") {
      changes.status = "sold";
    } else if (action === "relist") {
      if (effectiveStatus(row) === "active") throw conflict("This ad is already live");
      await this.assertRoomForOneMore(userId);
      changes.status = "active";
      changes.expiresAt = new Date(Date.now() + LISTING_LIFETIME_MS);
    }

    if (fields.title != null || fields.description != null) {
      this.assertAllowedText(fields.title ?? row.title, fields.description ?? row.description);
    }
    const isFree = fields.isFree ?? row.isFree;
    if (fields.price != null || fields.isFree != null) {
      changes.price = isFree ? 0 : (fields.price ?? row.price);
      this.assertPrice(changes.price, isFree);
    }
    if (images) changes.images = await this.resolveImages(userId, images, row.images);

    return serializeListing(await this.repos.listing.update(row.id, changes), userId);
  }

  async remove(userId: string, id: string) {
    const row = await this.owned(userId, id);
    await this.repos.listing.update(row.id, { status: "removed" });
    return { deleted: true };
  }

  async listUnderReview() {
    const rows = await this.repos.listing.listUnderReview();
    return rows.map((row) => ({ ...serializeListing(row), reportCount: row.reportCount }));
  }

  async moderate(id: string, action: "approve" | "remove") {
    const row = await this.repos.listing.findById(id);
    if (!row) throw notFound("Listing not found");
    if (action === "approve") {
      await this.repos.listing.dismissReports(id);
      await this.repos.listing.update(id, { status: "active", reportCount: 0 });
    } else {
      await this.repos.listing.update(id, { status: "removed" });
    }
    return { id, action };
  }

  private async assertRoomForOneMore(userId: string) {
    if ((await this.repos.listing.countLive(userId)) >= MAX_LIVE_LISTINGS) {
      throw unprocessable(
        `You can have ${MAX_LIVE_LISTINGS} live ads at a time. Mark one as sold or delete it.`,
      );
    }
  }

  private assertPrice(price: number, isFree: boolean) {
    if (!isFree && price < 1) throw badRequest("Enter a price, or mark the item as free");
  }

  private assertAllowedText(title: string, description: string) {
    const term = findProhibitedTerm(`${title}\n${description}`);
    if (term) {
      throw unprocessable(`"${term}" is not allowed on Buy / Sell`);
    }
  }

  private async resolveImages(userId: string, entries: string[], current: string[]) {
    const kept = new Map(current.map((url) => [toPublicMediaUrl(url) ?? url, url]));
    const urls: string[] = [];
    for (const entry of entries) {
      const existing = kept.get(entry);
      if (existing) {
        urls.push(existing);
        continue;
      }
      const asset = await this.repos.media.findOwnedByUser(entry, userId).catch(() => null);
      if (!asset || asset.status !== "UPLOADED" || !asset.url || asset.purpose !== "listing_image") {
        throw badRequest("A photo could not be attached. Upload it again.");
      }
      urls.push(asset.url);
    }
    return urls;
  }
}
