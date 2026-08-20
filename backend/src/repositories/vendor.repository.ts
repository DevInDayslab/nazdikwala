import { and, eq, ilike, or } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  categories,
  favorites,
  products,
  vendorPaymentProfiles,
  vendors,
} from "../db/schema/index.js";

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

  async findByNazdikwalaId(nazdikwalaId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(eq(vendors.uniqueNazdikwalaId, nazdikwalaId))
      .limit(1);
    return rows[0] ?? null;
  }

  async listAll() {
    return this.db.select().from(vendors);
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

  async listFavorites(userId: string) {
    return this.db
      .select({ favorite: favorites, vendor: vendors })
      .from(favorites)
      .innerJoin(vendors, eq(favorites.vendorId, vendors.id))
      .where(eq(favorites.userId, userId));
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
          or(ilike(products.name, pattern), ilike(vendors.name, pattern)),
        ),
      )
      .limit(limit);
  }

  async listCategories() {
    return this.db
      .select()
      .from(categories)
      .where(eq(categories.isActive, true));
  }
}
