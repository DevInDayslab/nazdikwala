import {
  and,
  asc,
  desc,
  eq,
  gt,
  sql,
} from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  integrationEntityMappings,
  integrationReconciliationCheckpoints,
  integrationSyncRuns,
  masterProducts,
  products,
} from "../db/schema/index.js";

export type EntityMappingRow = typeof integrationEntityMappings.$inferSelect;
export type SyncRunRow = typeof integrationSyncRuns.$inferSelect;
export type CheckpointRow = typeof integrationReconciliationCheckpoints.$inferSelect;

export type VendorProductWithMaster = {
  productId: string;
  masterProductId: string | null;
  barcode: string | null;
  sku: string | null;
  price: string;
};

export type ReconcileCounters = {
  linked: number;
  created: number;
  conflicts: number;
  failed: number;
};

export class IntegrationSyncRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findMappingById(id: string) {
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(eq(integrationEntityMappings.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async listMappedBillingBabaItemIds(integrationId: string) {
    const ids = new Set<string>();
    let cursor: string | undefined;
    for (;;) {
      const page = await this.listMappings({
        integrationId,
        entityType: "PRODUCT_ITEM",
        mappingStatus: "ACTIVE",
        cursor,
        limit: 200,
      });
      for (const row of page.data) {
        if (row.billingBabaItemId) {
          ids.add(row.billingBabaItemId);
        }
      }
      if (!page.nextCursor) {
        break;
      }
      cursor = page.nextCursor;
    }
    return ids;
  }

  async findActiveMappingByBbItem(
    integrationId: string,
    billingBabaItemId: string,
    exceptMappingId?: string,
  ) {
    const conditions = [
      eq(integrationEntityMappings.integrationId, integrationId),
      eq(integrationEntityMappings.entityType, "PRODUCT_ITEM"),
      eq(integrationEntityMappings.billingBabaItemId, billingBabaItemId),
      eq(integrationEntityMappings.mappingStatus, "ACTIVE"),
    ];
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(and(...conditions))
      .limit(5);
    return rows.find((row) => row.id !== exceptMappingId) ?? null;
  }

  async upsertProductMapping(input: {
    integrationId: string;
    vendorIntegrationId: string;
    nazdikwalaProductId: string;
    billingBabaItemId: string | null;
    mappingStatus: EntityMappingRow["mappingStatus"];
    matchMethod: EntityMappingRow["matchMethod"];
    metadata: Record<string, unknown>;
    matchedAt: Date | null;
  }) {
    const existing = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, input.integrationId),
          eq(integrationEntityMappings.entityType, "PRODUCT_ITEM"),
          eq(
            integrationEntityMappings.nazdikwalaProductId,
            input.nazdikwalaProductId,
          ),
        ),
      )
      .limit(1);
    const now = new Date();
    const patch = {
      billingBabaItemId: input.billingBabaItemId,
      mappingStatus: input.mappingStatus,
      matchMethod: input.matchMethod,
      metadata: input.metadata,
      matchedAt: input.matchedAt,
      updatedAt: now,
    };
    if (existing[0]) {
      const prior = (existing[0].metadata ?? {}) as Record<string, unknown>;
      const incoming = input.metadata ?? {};
      const mergedMetadata = {
        ...prior,
        ...incoming,
        pricing: {
          ...((prior.pricing as Record<string, unknown>) ?? {}),
          ...((incoming.pricing as Record<string, unknown>) ?? {}),
        },
      };
      const rows = await this.db
        .update(integrationEntityMappings)
        .set({ ...patch, metadata: mergedMetadata })
        .where(eq(integrationEntityMappings.id, existing[0].id))
        .returning();
      return { row: rows[0], created: false };
    }
    const rows = await this.db
      .insert(integrationEntityMappings)
      .values({
        integrationId: input.integrationId,
        vendorIntegrationId: input.vendorIntegrationId,
        entityType: "PRODUCT_ITEM",
        nazdikwalaProductId: input.nazdikwalaProductId,
        ...patch,
      })
      .returning();
    return { row: rows[0], created: true };
  }

  async updateMapping(
    id: string,
    patch: Partial<typeof integrationEntityMappings.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationEntityMappings)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(integrationEntityMappings.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async listMappings(input: {
    integrationId: string;
    entityType?: EntityMappingRow["entityType"];
    mappingStatus?: EntityMappingRow["mappingStatus"];
    cursor?: string;
    limit: number;
  }) {
    const limit = Math.min(Math.max(input.limit, 1), 100);
    const conditions = [
      eq(integrationEntityMappings.integrationId, input.integrationId),
    ];
    if (input.entityType) {
      conditions.push(eq(integrationEntityMappings.entityType, input.entityType));
    }
    if (input.mappingStatus) {
      conditions.push(
        eq(integrationEntityMappings.mappingStatus, input.mappingStatus),
      );
    }
    if (input.cursor) {
      conditions.push(gt(integrationEntityMappings.id, input.cursor));
    }
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(and(...conditions))
      .orderBy(asc(integrationEntityMappings.id))
      .limit(limit + 1);
  const hasMore = rows.length > limit;
  const data = hasMore ? rows.slice(0, limit) : rows;
  return {
    data,
    nextCursor: hasMore ? data[data.length - 1]?.id ?? null : null,
  };
  }

  async listAllVendorProductsWithMaster(vendorId: string) {
    const rows = await this.db
      .select({
        productId: products.id,
        masterProductId: products.masterProductId,
        barcode: masterProducts.barcode,
        sku: masterProducts.sku,
        price: products.price,
      })
      .from(products)
      .leftJoin(masterProducts, eq(products.masterProductId, masterProducts.id))
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)))
      .orderBy(asc(products.id));
    return rows as VendorProductWithMaster[];
  }

  async listVendorProductsAfterCursor(
    vendorId: string,
    cursor: string | null,
    limit: number,
  ) {
    const conditions = [
      eq(products.vendorId, vendorId),
      eq(products.isActive, true),
    ];
    if (cursor) {
      conditions.push(gt(products.id, cursor));
    }
    const rows = await this.db
      .select({
        productId: products.id,
        masterProductId: products.masterProductId,
        barcode: masterProducts.barcode,
        sku: masterProducts.sku,
        price: products.price,
      })
      .from(products)
      .leftJoin(masterProducts, eq(products.masterProductId, masterProducts.id))
      .where(and(...conditions))
      .orderBy(asc(products.id))
      .limit(limit);
    return rows as VendorProductWithMaster[];
  }

  async countVendorProducts(vendorId: string) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(products)
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)));
    return rows[0]?.count ?? 0;
  }

  async findSyncRunById(id: string) {
    const rows = await this.db
      .select()
      .from(integrationSyncRuns)
      .where(eq(integrationSyncRuns.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async findRunningSyncRun(integrationId: string) {
    const rows = await this.db
      .select()
      .from(integrationSyncRuns)
      .where(
        and(
          eq(integrationSyncRuns.integrationId, integrationId),
          eq(integrationSyncRuns.status, "RUNNING"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findLatestSyncRun(
    integrationId: string,
    runType: SyncRunRow["runType"],
  ) {
    const rows = await this.db
      .select()
      .from(integrationSyncRuns)
      .where(
        and(
          eq(integrationSyncRuns.integrationId, integrationId),
          eq(integrationSyncRuns.runType, runType),
        ),
      )
      .orderBy(desc(integrationSyncRuns.startedAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async createSyncRun(input: {
    integrationId: string;
    vendorIntegrationId: string;
    runType: SyncRunRow["runType"];
    entityType: SyncRunRow["entityType"];
    phase: SyncRunRow["phase"];
  }) {
    const rows = await this.db
      .insert(integrationSyncRuns)
      .values({
        integrationId: input.integrationId,
        vendorIntegrationId: input.vendorIntegrationId,
        runType: input.runType,
        status: "RUNNING",
        entityType: input.entityType,
        phase: input.phase,
        counters: { linked: 0, created: 0, conflicts: 0, failed: 0 },
        percentComplete: 0,
      })
      .returning();
    return rows[0];
  }

  async updateSyncRun(
    id: string,
    patch: Partial<typeof integrationSyncRuns.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationSyncRuns)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(integrationSyncRuns.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async getOrCreateCheckpoint(syncRunId: string) {
    const rows = await this.db
      .select()
      .from(integrationReconciliationCheckpoints)
      .where(
        and(
          eq(integrationReconciliationCheckpoints.syncRunId, syncRunId),
          eq(integrationReconciliationCheckpoints.entityType, "PRODUCT_ITEM"),
          eq(integrationReconciliationCheckpoints.phase, "MATCH"),
        ),
      )
      .limit(1);
    if (rows[0]) {
      return rows[0];
    }
    const created = await this.db
      .insert(integrationReconciliationCheckpoints)
      .values({
        syncRunId,
        entityType: "PRODUCT_ITEM",
        phase: "MATCH",
        bbItemsIndexed: false,
      })
      .returning();
    return created[0];
  }

  async updateCheckpointByRun(
    syncRunId: string,
    patch: Partial<typeof integrationReconciliationCheckpoints.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationReconciliationCheckpoints)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(integrationReconciliationCheckpoints.syncRunId, syncRunId))
      .returning();
    if (rows[0]) {
      return rows[0];
    }
    const created = await this.db
      .insert(integrationReconciliationCheckpoints)
      .values({
        syncRunId,
        entityType: "PRODUCT_ITEM",
        phase: "MATCH",
        ...patch,
      })
      .returning();
    return created[0];
  }

  async updateCheckpoint(
    id: string,
    patch: Partial<typeof integrationReconciliationCheckpoints.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationReconciliationCheckpoints)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(integrationReconciliationCheckpoints.id, id))
      .returning();
    return rows[0] ?? null;
  }
}
