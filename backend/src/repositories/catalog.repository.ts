import { and, asc, desc, eq, gte, inArray, isNull, lte, ne, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  catalogSections,
  inventory,
  productPriceHistory,
  products,
  restockRequests,
  services,
  vendors,
} from "../db/schema/index.js";

export function productPriceChanged(
  current: { price: string; mrp: string },
  patch: { price?: string; mrp?: string },
) {
  if (patch.price == null && patch.mrp == null) {
    return false;
  }
  return (
    (patch.price != null && patch.price !== current.price) ||
    (patch.mrp != null && patch.mrp !== current.mrp)
  );
}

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

  async listProductsByVendor(vendorId: string, limit?: number) {
    const query = this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)))
      .orderBy(asc(products.name));

    if (limit != null) {
      return query.limit(limit);
    }
    return query;
  }

  async listNearbySameSku(input: {
    masterProductId: string;
    excludeProductId: string;
    minLat: number;
    maxLat: number;
    minLng: number;
    maxLng: number;
    limit?: number;
  }) {
    return this.db
      .select({ product: products, vendor: vendors })
      .from(products)
      .innerJoin(vendors, eq(products.vendorId, vendors.id))
      .where(
        and(
          eq(products.masterProductId, input.masterProductId),
          ne(products.id, input.excludeProductId),
          eq(products.isActive, true),
          eq(products.isAvailable, true),
          eq(vendors.verificationStatus, "VERIFIED"),
          gte(vendors.latitude, String(input.minLat)),
          lte(vendors.latitude, String(input.maxLat)),
          gte(vendors.longitude, String(input.minLng)),
          lte(vendors.longitude, String(input.maxLng)),
        ),
      )
      .limit(input.limit ?? 20);
  }

  async listAvailableProductsByVendor(vendorId: string, limit?: number) {
    // ponytail: over-fetch then filter availability in memory; move availability into SQL if preview counts drift.
    const fetchLimit = limit != null ? limit * 3 : undefined;
    const rows = await this.listProductsByVendor(vendorId, fetchLimit);
    const available = rows.filter((row) =>
      this.isProductAvailable(row.product, row.inventory),
    );
    return limit != null ? available.slice(0, limit) : available;
  }

  async listAvailableProductsByVendorIds(vendorIds: string[]) {
    if (vendorIds.length === 0) return [];
    const rows = await this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(
        and(inArray(products.vendorId, vendorIds), eq(products.isActive, true)),
      );
    return rows.filter((row) =>
      this.isProductAvailable(row.product, row.inventory),
    );
  }

  async countActiveProductsByVendor(vendorId: string) {
    const [row] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(products)
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)));
    return row?.count ?? 0;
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

  async findProductsWithInventory(productIds: string[]) {
    const unique = [...new Set(productIds)];
    if (unique.length === 0) {
      return new Map<string, { product: typeof products.$inferSelect; inventory: typeof inventory.$inferSelect | null }>();
    }
    const rows = await this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(inArray(products.id, unique));
    return new Map(rows.map((row) => [row.product.id, row]));
  }

  async listPriceHistory(productId: string, limit = 50) {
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
    if (stock.availableToSellQuantity != null) {
      const bbQty = Number(stock.availableToSellQuantity);
      if (Number.isFinite(bbQty) && bbQty <= 0) {
        return false;
      }
    } else if (stock.quantity != null && stock.quantity <= 0) {
      return false;
    }
    return true;
  }

  async findProductForVendor(productId: string, vendorId: string) {
    const rows = await this.db
      .select({
        product: products,
        inventory: inventory,
      })
      .from(products)
      .leftJoin(inventory, eq(inventory.productId, products.id))
      .where(
        and(eq(products.id, productId), eq(products.vendorId, vendorId)),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findSectionByVendorSlug(vendorId: string, slug: string) {
    const rows = await this.db
      .select()
      .from(catalogSections)
      .where(
        and(
          eq(catalogSections.vendorId, vendorId),
          eq(catalogSections.slug, slug),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findSectionForVendor(sectionId: string, vendorId: string) {
    const rows = await this.db
      .select()
      .from(catalogSections)
      .where(
        and(
          eq(catalogSections.id, sectionId),
          eq(catalogSections.vendorId, vendorId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async setSectionActive(sectionId: string, isActive: boolean) {
    const rows = await this.db
      .update(catalogSections)
      .set({ isActive, updatedAt: new Date() })
      .where(eq(catalogSections.id, sectionId))
      .returning();
    return rows[0] ?? null;
  }

  async deactivateSection(vendorId: string, sectionId: string) {
    await this.db.transaction(async (tx) => {
      await tx
        .update(products)
        .set({ catalogSectionId: null, updatedAt: new Date() })
        .where(
          and(
            eq(products.vendorId, vendorId),
            eq(products.catalogSectionId, sectionId),
          ),
        );
      await tx
        .update(services)
        .set({ catalogSectionId: null, updatedAt: new Date() })
        .where(
          and(
            eq(services.vendorId, vendorId),
            eq(services.catalogSectionId, sectionId),
          ),
        );
      await tx
        .update(catalogSections)
        .set({ isActive: false, updatedAt: new Date() })
        .where(
          and(
            eq(catalogSections.id, sectionId),
            eq(catalogSections.vendorId, vendorId),
          ),
        );
    });
  }

  async maxSectionSortOrder(vendorId: string) {
    const rows = await this.db
      .select({ sortOrder: catalogSections.sortOrder })
      .from(catalogSections)
      .where(eq(catalogSections.vendorId, vendorId))
      .orderBy(desc(catalogSections.sortOrder))
      .limit(1);
    return rows[0]?.sortOrder ?? -1;
  }

  async updateSection(
    sectionId: string,
    vendorId: string,
    patch: {
      name?: string;
      slug?: string;
      imageUrl?: string | null;
      sortOrder?: number;
    },
  ) {
    const rows = await this.db
      .update(catalogSections)
      .set({ ...patch, updatedAt: new Date() })
      .where(
        and(
          eq(catalogSections.id, sectionId),
          eq(catalogSections.vendorId, vendorId),
        ),
      )
      .returning();
    return rows[0] ?? null;
  }

  async reorderSections(vendorId: string, sectionIds: string[]) {
    const now = new Date();
    await this.db.transaction(async (tx) => {
      for (let index = 0; index < sectionIds.length; index += 1) {
        await tx
          .update(catalogSections)
          .set({ sortOrder: index, updatedAt: now })
          .where(
            and(
              eq(catalogSections.id, sectionIds[index]!),
              eq(catalogSections.vendorId, vendorId),
            ),
          );
      }
    });
  }

  async createSection(input: {
    vendorId: string;
    name: string;
    slug: string;
    description?: string | null;
    imageUrl?: string | null;
    sortOrder?: number;
  }) {
    const rows = await this.db
      .insert(catalogSections)
      .values({
        vendorId: input.vendorId,
        name: input.name,
        slug: input.slug,
        description: input.description ?? null,
        imageUrl: input.imageUrl ?? null,
        sortOrder: input.sortOrder ?? 0,
      })
      .returning();
    return rows[0]!;
  }

  async createProduct(input: {
    vendorId: string;
    name: string;
    price: string;
    mrp: string;
    description?: string | null;
    subtitle?: string | null;
    imageUrl?: string | null;
    galleryUrls?: string[] | null;
    quantityLabel?: string | null;
    catalogSectionId?: string | null;
    isVeg?: boolean | null;
    supportsPickup?: boolean;
    supportsDelivery?: boolean;
    deliveryFee?: string;
    isAvailable?: boolean;
    quantity?: number | null;
    masterProductId?: string | null;
    needsReview?: boolean;
    requiresPreparation?: boolean;
  }) {
    const rows = await this.db
      .insert(products)
      .values({
        vendorId: input.vendorId,
        name: input.name,
        price: input.price,
        mrp: input.mrp,
        description: input.description ?? null,
        subtitle: input.subtitle ?? null,
        imageUrl: input.imageUrl ?? null,
        galleryUrls: input.galleryUrls ?? null,
        quantityLabel: input.quantityLabel ?? null,
        catalogSectionId: input.catalogSectionId ?? null,
        isVeg: input.isVeg ?? null,
        supportsPickup: input.supportsPickup ?? true,
        supportsDelivery: input.supportsDelivery ?? true,
        deliveryFee: input.deliveryFee ?? "0",
        isAvailable: input.isAvailable ?? true,
        masterProductId: input.masterProductId ?? null,
        needsReview: input.needsReview ?? false,
        requiresPreparation: input.requiresPreparation ?? true,
      })
      .returning();
    const product = rows[0]!;

    await this.db.insert(productPriceHistory).values({
      productId: product.id,
      price: product.price,
      mrp: product.mrp,
    });

    if (input.quantity != null) {
      await this.db.insert(inventory).values({
        productId: product.id,
        quantity: input.quantity,
        isAvailable: input.quantity > 0,
      });
    }

    return product;
  }

  async updateProduct(
    productId: string,
    input: Partial<{
      name: string;
      price: string;
      mrp: string;
      description: string | null;
      subtitle: string | null;
      imageUrl: string | null;
      galleryUrls: string[] | null;
      quantityLabel: string | null;
      catalogSectionId: string | null;
      isVeg: boolean | null;
      supportsPickup: boolean;
      supportsDelivery: boolean;
      deliveryFee: string;
      isAvailable: boolean;
      masterProductId: string | null;
      needsReview: boolean;
      requiresPreparation: boolean;
    }>,
  ) {
    const currentRows = await this.db
      .select()
      .from(products)
      .where(eq(products.id, productId))
      .limit(1);
    const current = currentRows[0];
    if (!current) return null;

    const rows = await this.db
      .update(products)
      .set({
        ...input,
        updatedAt: new Date(),
      })
      .where(eq(products.id, productId))
      .returning();
    const product = rows[0];
    if (!product) return null;

    if (productPriceChanged(current, input)) {
      const now = new Date();
      await this.db
        .update(productPriceHistory)
        .set({ effectiveTo: now })
        .where(
          and(
            eq(productPriceHistory.productId, productId),
            isNull(productPriceHistory.effectiveTo),
          ),
        );
      await this.db.insert(productPriceHistory).values({
        productId: product.id,
        price: product.price,
        mrp: product.mrp,
        effectiveFrom: now,
      });
    }

    return product;
  }

  async softDeleteProduct(productId: string) {
    const rows = await this.db
      .update(products)
      .set({
        isActive: false,
        isAvailable: false,
        updatedAt: new Date(),
      })
      .where(eq(products.id, productId))
      .returning();
    return rows[0] ?? null;
  }

  async softDeleteAllProductsForVendor(vendorId: string) {
    await this.db
      .update(products)
      .set({
        isActive: false,
        isAvailable: false,
        updatedAt: new Date(),
      })
      .where(eq(products.vendorId, vendorId));
  }

  async softDeleteAllServicesForVendor(vendorId: string) {
    await this.db
      .update(services)
      .set({
        isActive: false,
        isAvailable: false,
        updatedAt: new Date(),
      })
      .where(eq(services.vendorId, vendorId));
  }

  async updateInventory(
    productId: string,
    input: {
      quantity?: number | null;
      isAvailable?: boolean;
    },
  ) {
    const existing = await this.db
      .select()
      .from(inventory)
      .where(eq(inventory.productId, productId))
      .limit(1);

    if (existing[0]) {
      const rows = await this.db
        .update(inventory)
        .set({
          quantity:
            input.quantity === undefined ? existing[0].quantity : input.quantity,
          isAvailable:
            input.isAvailable === undefined
              ? existing[0].isAvailable
              : input.isAvailable,
          updatedAt: new Date(),
        })
        .where(eq(inventory.productId, productId))
        .returning();
      return rows[0] ?? null;
    }

    const rows = await this.db
      .insert(inventory)
      .values({
        productId,
        quantity: input.quantity ?? null,
        isAvailable: input.isAvailable ?? true,
      })
      .returning();
    return rows[0] ?? null;
  }

  async bulkUpdateAvailability(input: {
    vendorId: string;
    catalogSectionId?: string;
    categoryId?: string;
    isAvailable: boolean;
  }) {
    const conditions = [eq(products.vendorId, input.vendorId)];
    if (input.catalogSectionId) {
      conditions.push(eq(products.catalogSectionId, input.catalogSectionId));
    }
    if (input.categoryId) {
      conditions.push(eq(products.categoryId, input.categoryId));
    }

    const rows = await this.db
      .update(products)
      .set({
        isAvailable: input.isAvailable,
        updatedAt: new Date(),
      })
      .where(and(...conditions))
      .returning({ id: products.id });

    for (const row of rows) {
      await this.updateInventory(row.id, { isAvailable: input.isAvailable });
    }

    return rows.length;
  }

  async listRestockRequesters(productId: string) {
    return this.db
      .select()
      .from(restockRequests)
      .where(eq(restockRequests.productId, productId));
  }

  async fulfillRestockRequests(productId: string) {
    await this.db
      .update(restockRequests)
      .set({ status: "FULFILLED", updatedAt: new Date() })
      .where(eq(restockRequests.productId, productId));
  }

  async listOwnedServicesByVendor(vendorId: string) {
    return this.db
      .select()
      .from(services)
      .where(and(eq(services.vendorId, vendorId), eq(services.isActive, true)))
      .orderBy(asc(services.sortOrder), asc(services.name));
  }

  async findServiceForVendor(serviceId: string, vendorId: string) {
    const rows = await this.db
      .select()
      .from(services)
      .where(and(eq(services.id, serviceId), eq(services.vendorId, vendorId)))
      .limit(1);
    return rows[0] ?? null;
  }

  async createService(input: {
    vendorId: string;
    name: string;
    price: string;
    description?: string | null;
    imageUrl?: string | null;
    durationMinutes?: number | null;
    catalogSectionId?: string | null;
    isAvailable?: boolean;
    needsReview?: boolean;
  }) {
    const rows = await this.db
      .insert(services)
      .values({
        vendorId: input.vendorId,
        name: input.name,
        price: input.price,
        description: input.description ?? null,
        imageUrl: input.imageUrl ?? null,
        durationMinutes: input.durationMinutes ?? null,
        catalogSectionId: input.catalogSectionId ?? null,
        isAvailable: input.isAvailable ?? true,
        needsReview: input.needsReview ?? false,
      })
      .returning();
    return rows[0]!;
  }

  async updateService(
    serviceId: string,
    input: Partial<{
      name: string;
      price: string;
      description: string | null;
      imageUrl: string | null;
      durationMinutes: number | null;
      catalogSectionId: string | null;
      isAvailable: boolean;
      needsReview: boolean;
      isActive: boolean;
    }>,
  ) {
    const rows = await this.db
      .update(services)
      .set({
        ...input,
        updatedAt: new Date(),
      })
      .where(eq(services.id, serviceId))
      .returning();
    return rows[0] ?? null;
  }
}
