import { and, asc, desc, eq, isNull } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  catalogSections,
  inventory,
  productPriceHistory,
  products,
  services,
} from "../db/schema/index.js";

export class CatalogRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listSectionsByVendor(vendorId: string) {
    return this.db
      .select()
      .from(catalogSections)
      .where(
        and(
          eq(catalogSections.vendorId, vendorId),
          eq(catalogSections.isActive, true),
        ),
      )
      .orderBy(asc(catalogSections.sortOrder), asc(catalogSections.name));
  }

  async listProductsByVendor(vendorId: string) {
    return this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)))
      .orderBy(asc(products.name));
  }

  async listAvailableProductsByVendor(vendorId: string) {
    const rows = await this.listProductsByVendor(vendorId);
    return rows.filter((row) => this.isProductAvailable(row.product, row.inventory));
  }

  async listServicesByVendor(vendorId: string) {
    return this.db
      .select()
      .from(services)
      .where(
        and(
          eq(services.vendorId, vendorId),
          eq(services.isActive, true),
          eq(services.isAvailable, true),
        ),
      )
      .orderBy(asc(services.sortOrder), asc(services.name));
  }

  async findProductWithInventory(productId: string) {
    const rows = await this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(eq(products.id, productId))
      .limit(1);
    return rows[0] ?? null;
  }

  async listPriceHistory(productId: string, limit = 10) {
    return this.db
      .select()
      .from(productPriceHistory)
      .where(eq(productPriceHistory.productId, productId))
      .orderBy(desc(productPriceHistory.effectiveFrom))
      .limit(limit);
  }

  async listUnsectionedProducts(vendorId: string) {
    return this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(
        and(
          eq(products.vendorId, vendorId),
          eq(products.isActive, true),
          isNull(products.catalogSectionId),
        ),
      )
      .orderBy(asc(products.name));
  }

  async listUnsectionedServices(vendorId: string) {
    return this.db
      .select()
      .from(services)
      .where(
        and(
          eq(services.vendorId, vendorId),
          eq(services.isActive, true),
          eq(services.isAvailable, true),
          isNull(services.catalogSectionId),
        ),
      )
      .orderBy(asc(services.sortOrder), asc(services.name));
  }

  isProductAvailable(
    product: typeof products.$inferSelect,
    stock: typeof inventory.$inferSelect | null,
  ) {
    if (!product.isAvailable) {
      return false;
    }
    if (!stock) {
      return true;
    }
    if (!stock.isAvailable) {
      return false;
    }
    if (stock.quantity != null && stock.quantity <= 0) {
      return false;
    }
    return true;
  }
}
