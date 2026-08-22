import { and, eq, gte, ilike, inArray, lte, or } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  categories,
  favorites,
  products,
  vendorOperatingHours,
  vendorPaymentProfiles,
  vendors,
} from "../db/schema/index.js";

export type DiscoverCandidatesInput = {
  minLat: number;
  maxLat: number;
  minLng: number;
  maxLng: number;
  categoryId?: string;
  vendorKind?: "SHOP" | "SERVICE_PROVIDER";
  lateNight?: boolean;
  minRating?: number;
  query?: string;
};

export class VendorRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findById(vendorId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(eq(vendors.id, vendorId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findVerifiedById(vendorId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(
        and(
          eq(vendors.id, vendorId),
          eq(vendors.verificationStatus, "VERIFIED"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findByNazdikwalaId(nazdikwalaId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(eq(vendors.uniqueNazdikwalaId, nazdikwalaId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findVerifiedByNazdikwalaId(nazdikwalaId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(
        and(
          eq(vendors.uniqueNazdikwalaId, nazdikwalaId),
          eq(vendors.verificationStatus, "VERIFIED"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async listAll() {
    return this.db.select().from(vendors);
  }

  async discoverCandidates(input: DiscoverCandidatesInput) {
    const conditions = [
      eq(vendors.verificationStatus, "VERIFIED"),
      gte(vendors.latitude, String(input.minLat)),
      lte(vendors.latitude, String(input.maxLat)),
      gte(vendors.longitude, String(input.minLng)),
      lte(vendors.longitude, String(input.maxLng)),
    ];

    if (input.categoryId) {
      conditions.push(eq(vendors.categoryId, input.categoryId));
    }

    if (input.vendorKind) {
      conditions.push(eq(vendors.vendorKind, input.vendorKind));
    }

    if (input.lateNight) {
      conditions.push(eq(vendors.isLateNight, true));
    }

    if (input.minRating != null) {
      conditions.push(
        gte(vendors.ratingAverage, String(input.minRating.toFixed(2))),
      );
    }

    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(vendors.name, pattern),
          ilike(vendors.locality, pattern),
          ilike(vendors.city, pattern),
        )!,
      );
    }

    return this.db
      .select()
      .from(vendors)
      .where(and(...conditions));
  }

  async listOperatingHours(vendorIds: string[]) {
    if (vendorIds.length === 0) {
      return [];
    }

    return this.db
      .select()
      .from(vendorOperatingHours)
      .where(inArray(vendorOperatingHours.vendorId, vendorIds));
  }

  async getOperatingHours(vendorId: string) {
    return this.db
      .select()
      .from(vendorOperatingHours)
      .where(eq(vendorOperatingHours.vendorId, vendorId));
  }

  async getPaymentProfile(vendorId: string) {
    const rows = await this.db
      .select()
      .from(vendorPaymentProfiles)
      .where(eq(vendorPaymentProfiles.vendorId, vendorId))
      .limit(1);
    return rows[0] ?? null;
  }

  async listProducts(vendorId: string) {
    return this.db
      .select()
      .from(products)
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)));
  }

  async listFavoriteVendorIds(userId: string) {
    const rows = await this.db
      .select({ vendorId: favorites.vendorId })
      .from(favorites)
      .where(eq(favorites.userId, userId));
    return new Set(rows.map((row) => row.vendorId));
  }

  async listFavorites(userId: string) {
    return this.db
      .select({ favorite: favorites, vendor: vendors })
      .from(favorites)
      .innerJoin(vendors, eq(favorites.vendorId, vendors.id))
      .where(
        and(
          eq(favorites.userId, userId),
          eq(vendors.verificationStatus, "VERIFIED"),
        ),
      );
  }

  async addFavorite(userId: string, vendorId: string) {
    const rows = await this.db
      .insert(favorites)
      .values({ userId, vendorId })
      .onConflictDoNothing()
      .returning();
    return rows[0];
  }

  async removeFavorite(userId: string, vendorId: string) {
    await this.db
      .delete(favorites)
      .where(
        and(eq(favorites.userId, userId), eq(favorites.vendorId, vendorId)),
      );
  }

  async searchProducts(query: string, limit = 20) {
    const pattern = `%${query}%`;
    return this.db
      .select({ product: products, vendor: vendors })
      .from(products)
      .innerJoin(vendors, eq(products.vendorId, vendors.id))
      .where(
        and(
          eq(products.isActive, true),
          eq(products.isAvailable, true),
          eq(vendors.verificationStatus, "VERIFIED"),
          or(ilike(products.name, pattern), ilike(vendors.name, pattern)),
        ),
      )
      .limit(limit);
  }

  async searchVendors(query: string, limit = 20) {
    const pattern = `%${query}%`;
    return this.db
      .select()
      .from(vendors)
      .where(
        and(
          eq(vendors.verificationStatus, "VERIFIED"),
          or(
            ilike(vendors.name, pattern),
            ilike(vendors.locality, pattern),
            ilike(vendors.uniqueNazdikwalaId, pattern),
          ),
        ),
      )
      .limit(limit);
  }

  async listCategories(vendorKind?: "SHOP" | "SERVICE_PROVIDER") {
    const conditions = [eq(categories.isActive, true)];
    if (vendorKind) {
      conditions.push(eq(categories.vendorKind, vendorKind));
    }

    return this.db
      .select()
      .from(categories)
      .where(and(...conditions))
      .orderBy(categories.name);
  }

  async findCategoryBySlug(slug: string) {
    const rows = await this.db
      .select()
      .from(categories)
      .where(and(eq(categories.slug, slug), eq(categories.isActive, true)))
      .limit(1);
    return rows[0] ?? null;
  }

  async findCategoryById(categoryId: string) {
    const rows = await this.db
      .select()
      .from(categories)
      .where(eq(categories.id, categoryId))
      .limit(1);
    return rows[0] ?? null;
  }
}

export function boundingBox(
  lat: number,
  lng: number,
  radiusMeters: number,
): { minLat: number; maxLat: number; minLng: number; maxLng: number } {
  const latDelta = radiusMeters / 111_320;
  const lngDelta =
    radiusMeters / (111_320 * Math.max(Math.cos((lat * Math.PI) / 180), 0.01));

  return {
    minLat: lat - latDelta,
    maxLat: lat + latDelta,
    minLng: lng - lngDelta,
    maxLng: lng + lngDelta,
  };
}
