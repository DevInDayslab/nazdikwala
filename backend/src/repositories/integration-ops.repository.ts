import {
  and,
  asc,
  desc,
  eq,
  inArray,
  isNotNull,
  isNull,
  lt,
  lte,
  or,
  sql,
} from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  integrationEntityMappings,
  integrationEvents,
  integrationMarketplaceReservations,
  integrationOutboundDeliveries,
  integrationPartnerNonces,
  integrationReconciliationCheckpoints,
  integrationSyncRuns,
  inventory,
  products,
  orders,
} from "../db/schema/index.js";
import { vendorIntegrations } from "../db/schema/platform.js";
import { isPgUniqueViolation } from "../utils/errors.js";
import {
  parseAutoMarkOutOfStockWhenZero,
} from "../services/integration-mapping.service.js";

export type IntegrationEventRow = typeof integrationEvents.$inferSelect;
export type OutboundDeliveryRow = typeof integrationOutboundDeliveries.$inferSelect;
export type ReservationRow = typeof integrationMarketplaceReservations.$inferSelect;

export class IntegrationOpsRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async insertEvent(input: typeof integrationEvents.$inferInsert) {
    try {
      const rows = await this.db
        .insert(integrationEvents)
        .values(input)
        .returning();
      return { row: rows[0]!, inserted: true };
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        const existing = await this.findEventByEventId(
          input.integrationId,
          input.eventId,
        );
        return { row: existing!, inserted: false };
      }
      throw error;
    }
  }

  async findEventByEventId(integrationId: string, eventId: string) {
    const rows = await this.db
      .select()
      .from(integrationEvents)
      .where(
        and(
          eq(integrationEvents.integrationId, integrationId),
          eq(integrationEvents.eventId, eventId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findAppliedEchoKey(integrationId: string, echoKey: string) {
    const rows = await this.db
      .select()
      .from(integrationEvents)
      .where(
        and(
          eq(integrationEvents.integrationId, integrationId),
          eq(integrationEvents.echoSuppressKey, echoKey),
          inArray(integrationEvents.applyStatus, ["APPLIED", "SKIPPED_ECHO"]),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async updateEvent(
    id: string,
    patch: Partial<typeof integrationEvents.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationEvents)
      .set(patch)
      .where(eq(integrationEvents.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async findMappingRevisionState(
    integrationId: string,
    entityMappingId: string,
  ) {
    const rows = await this.db
      .select({ metadata: integrationEntityMappings.metadata })
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, integrationId),
          eq(integrationEntityMappings.id, entityMappingId),
        ),
      )
      .limit(1);
    const meta = (rows[0]?.metadata ?? {}) as Record<string, unknown>;
    const pricing = (meta.pricing ?? {}) as Record<string, unknown>;
    return {
      lastBbPriceRevision: String(pricing.last_bb_price_revision ?? ""),
      lastInventoryRevision: String(meta.last_inventory_revision ?? ""),
    };
  }

  async findProductMapping(
    integrationId: string,
    entityMappingId: string,
  ) {
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, integrationId),
          eq(integrationEntityMappings.id, entityMappingId),
          eq(integrationEntityMappings.entityType, "PRODUCT_ITEM"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findActiveProductMappingByBbItem(
    integrationId: string,
    billingBabaItemId: string,
  ) {
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, integrationId),
          eq(integrationEntityMappings.entityType, "PRODUCT_ITEM"),
          eq(integrationEntityMappings.billingBabaItemId, billingBabaItemId),
          eq(integrationEntityMappings.mappingStatus, "ACTIVE"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findActiveProductMappingByProductId(
    integrationId: string,
    productId: string,
  ) {
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, integrationId),
          eq(integrationEntityMappings.entityType, "PRODUCT_ITEM"),
          eq(integrationEntityMappings.nazdikwalaProductId, productId),
          eq(integrationEntityMappings.mappingStatus, "ACTIVE"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async updateMappingMetadata(
    id: string,
    metadata: Record<string, unknown>,
  ) {
    const rows = await this.db
      .update(integrationEntityMappings)
      .set({ metadata, updatedAt: new Date() })
      .where(eq(integrationEntityMappings.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async updateProductPrice(productId: string, price: string) {
    await this.db
      .update(products)
      .set({ price, updatedAt: new Date() })
      .where(eq(products.id, productId));
  }

  async upsertInventoryAvailability(input: {
    productId: string;
    availableToSell: string;
    baseUnit: string | null;
    computedAt: Date;
    staleAfter: Date | null;
    integrationUuid?: string | null;
  }) {
    const existing = await this.db
      .select()
      .from(inventory)
      .where(eq(inventory.productId, input.productId))
      .limit(1);
    const bbQty = Number(input.availableToSell);
    const inStockFromBb =
      Number.isFinite(bbQty) && bbQty > 0;
  const patch = {
      availableToSellQuantity: input.availableToSell,
      bbBaseUnit: input.baseUnit,
      availabilityComputedAt: input.computedAt,
      availabilityStaleAfter: input.staleAfter,
      updatedAt: new Date(),
    };
    let autoMark = false;
    if (input.integrationUuid) {
      const rows = await this.db
        .select({ settings: vendorIntegrations.settings })
        .from(vendorIntegrations)
        .where(eq(vendorIntegrations.integrationId, input.integrationUuid))
        .limit(1);
      autoMark = parseAutoMarkOutOfStockWhenZero(
        rows[0]?.settings as Record<string, unknown> | undefined,
      );
    }
    if (existing[0]) {
      await this.db
        .update(inventory)
        .set(
          autoMark
            ? { ...patch, isAvailable: inStockFromBb }
            : patch,
        )
        .where(eq(inventory.id, existing[0].id));
    } else {
      await this.db.insert(inventory).values({
        productId: input.productId,
        isAvailable: autoMark ? inStockFromBb : true,
        ...patch,
      });
    }
    if (autoMark) {
      await this.db
        .update(products)
        .set({ isAvailable: inStockFromBb, updatedAt: new Date() })
        .where(eq(products.id, input.productId));
    }
  }

  async enqueueOutbound(input: typeof integrationOutboundDeliveries.$inferInsert) {
    try {
      const rows = await this.db
        .insert(integrationOutboundDeliveries)
        .values(input)
        .returning();
      return { row: rows[0]!, created: true };
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        const rows = await this.db
          .select()
          .from(integrationOutboundDeliveries)
          .where(
            and(
              eq(integrationOutboundDeliveries.integrationId, input.integrationId),
              eq(integrationOutboundDeliveries.kind, input.kind),
              eq(
                integrationOutboundDeliveries.idempotencyKey,
                input.idempotencyKey,
              ),
            ),
          )
          .limit(1);
        return { row: rows[0]!, created: false };
      }
      throw error;
    }
  }

  async countPeerNotReadyOutbound(integrationId: string): Promise<number> {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(integrationOutboundDeliveries)
      .where(
        and(
          eq(integrationOutboundDeliveries.integrationId, integrationId),
          eq(integrationOutboundDeliveries.status, "PEER_NOT_READY"),
        ),
      );
    return Number(rows[0]?.count ?? 0);
  }

  async findOutboundById(id: string) {
    const rows = await this.db
      .select()
      .from(integrationOutboundDeliveries)
      .where(eq(integrationOutboundDeliveries.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  private static rowsFromExecute(result: unknown): Array<Record<string, unknown>> {
    if (Array.isArray(result)) {
      return result as Array<Record<string, unknown>>;
    }
    if (
      result &&
      typeof result === "object" &&
      "rows" in result &&
      Array.isArray((result as { rows: unknown }).rows)
    ) {
      return (result as { rows: Array<Record<string, unknown>> }).rows;
    }
    return [];
  }

  /** Claims due outbox rows for this worker (multi-instance safe). */
  async claimPendingOutbound(limit: number) {
    const nowIso = new Date().toISOString();
    return this.db.transaction(async (tx) => {
      const locked = await tx.execute(sql`
        SELECT id
        FROM integration_outbound_deliveries
        WHERE status = 'PENDING' AND next_retry_at <= ${nowIso}::timestamptz
        ORDER BY next_retry_at ASC
        LIMIT ${limit}
        FOR UPDATE SKIP LOCKED
      `);
      const ids = IntegrationOpsRepository.rowsFromExecute(locked)
        .map((row) => String(row.id ?? ""))
        .filter(Boolean);
      if (ids.length === 0) {
        return [] as OutboundDeliveryRow[];
      }
      return tx
        .select()
        .from(integrationOutboundDeliveries)
        .where(inArray(integrationOutboundDeliveries.id, ids));
    });
  }

  async listPendingOutbound(limit: number) {
    return this.claimPendingOutbound(limit);
  }

  async claimStaleRunningSyncRuns(cutoff: Date, limit = 20) {
    const cutoffIso = cutoff.toISOString();
    return this.db.transaction(async (tx) => {
      const locked = await tx.execute(sql`
        SELECT id
        FROM integration_sync_runs
        WHERE status = 'RUNNING' AND updated_at < ${cutoffIso}::timestamptz
        ORDER BY updated_at ASC
        LIMIT ${limit}
        FOR UPDATE SKIP LOCKED
      `);
      const ids = IntegrationOpsRepository.rowsFromExecute(locked)
        .map((row) => String(row.id ?? ""))
        .filter(Boolean);
      if (ids.length === 0) {
        return [] as (typeof integrationSyncRuns.$inferSelect)[];
      }
      const touch = new Date();
      return tx
        .update(integrationSyncRuns)
        .set({ updatedAt: touch })
        .where(inArray(integrationSyncRuns.id, ids))
        .returning();
    });
  }

  async updateOutbound(
    id: string,
    patch: Partial<typeof integrationOutboundDeliveries.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationOutboundDeliveries)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(integrationOutboundDeliveries.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async updateOutboundIfPending(
    id: string,
    patch: Partial<typeof integrationOutboundDeliveries.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationOutboundDeliveries)
      .set({ ...patch, updatedAt: new Date() })
      .where(
        and(
          eq(integrationOutboundDeliveries.id, id),
          eq(integrationOutboundDeliveries.status, "PENDING"),
        ),
      )
      .returning();
    return rows[0] ?? null;
  }

  async requeuePeerNotReadyOutbound(limit: number): Promise<{ requeued: number }> {
    const result = await this.db.execute(sql`
      WITH picked AS (
        SELECT id
        FROM integration_outbound_deliveries
        WHERE status = 'PEER_NOT_READY'
           OR (status = 'FAILED' AND last_error_code LIKE 'HTTP_404%')
        ORDER BY updated_at ASC
        LIMIT ${limit}
      )
      UPDATE integration_outbound_deliveries AS d
      SET
        status = 'PENDING',
        attempts = 0,
        next_retry_at = now(),
        updated_at = now()
      FROM picked
      WHERE d.id = picked.id
      RETURNING d.id
    `);
    const rows = IntegrationOpsRepository.rowsFromExecute(result);
    return { requeued: rows.length };
  }

  async createReservation(input: typeof integrationMarketplaceReservations.$inferInsert) {
    try {
      const rows = await this.db
        .insert(integrationMarketplaceReservations)
        .values(input)
        .returning();
      return { row: rows[0]!, created: true };
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        const rows = await this.db
          .select()
          .from(integrationMarketplaceReservations)
          .where(
            and(
              eq(
                integrationMarketplaceReservations.integrationId,
                input.integrationId,
              ),
              eq(
                integrationMarketplaceReservations.idempotencyKey,
                input.idempotencyKey,
              ),
            ),
          )
          .limit(1);
        return { row: rows[0]!, created: false };
      }
      throw error;
    }
  }

  async findReservation(id: string) {
    const rows = await this.db
      .select()
      .from(integrationMarketplaceReservations)
      .where(eq(integrationMarketplaceReservations.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async sumActiveReservations(integrationId: string, productId: string) {
    const rows = await this.db
      .select({
        total: sql<string>`coalesce(sum(${integrationMarketplaceReservations.quantity}), 0)`,
      })
      .from(integrationMarketplaceReservations)
      .where(
        and(
          eq(integrationMarketplaceReservations.integrationId, integrationId),
          eq(integrationMarketplaceReservations.productId, productId),
          eq(integrationMarketplaceReservations.status, "ACTIVE"),
        ),
      );
    return rows[0]?.total ?? "0";
  }

  async reserveQuantityAtomic(input: {
    integrationId: string;
    vendorId: string;
    productId: string;
    quantity: string;
    orderId: string | null;
    expiresAt: Date;
    idempotencyKey: string;
  }) {
    return this.db.transaction(async (tx) => {
      const inv = await tx
        .select()
        .from(inventory)
        .where(eq(inventory.productId, input.productId))
        .limit(1);
      const available = inv[0]?.availableToSellQuantity ?? "0";
      const reserved = await tx
        .select({
          total: sql<string>`coalesce(sum(${integrationMarketplaceReservations.quantity}), 0)`,
        })
        .from(integrationMarketplaceReservations)
        .where(
          and(
            eq(integrationMarketplaceReservations.integrationId, input.integrationId),
            eq(integrationMarketplaceReservations.productId, input.productId),
            eq(integrationMarketplaceReservations.status, "ACTIVE"),
          ),
        );
      const reservedQty = reserved[0]?.total ?? "0";
      const free = Number(available) - Number(reservedQty);
      if (free < Number(input.quantity)) {
        return { ok: false as const, reason: "INSUFFICIENT_AVAILABLE" };
      }
      try {
        const rows = await tx
          .insert(integrationMarketplaceReservations)
          .values({
            integrationId: input.integrationId,
            vendorId: input.vendorId,
            productId: input.productId,
            quantity: input.quantity,
            orderId: input.orderId,
            expiresAt: input.expiresAt,
            idempotencyKey: input.idempotencyKey,
            status: "ACTIVE",
          })
          .returning();
        return { ok: true as const, reservation: rows[0]! };
      } catch (error) {
        if (!isPgUniqueViolation(error)) {
          throw error;
        }
        const existing = await tx
          .select()
          .from(integrationMarketplaceReservations)
          .where(
            and(
              eq(
                integrationMarketplaceReservations.integrationId,
                input.integrationId,
              ),
              eq(
                integrationMarketplaceReservations.idempotencyKey,
                input.idempotencyKey,
              ),
            ),
          )
          .limit(1);
        return { ok: true as const, reservation: existing[0]! };
      }
    });
  }

  async updateReservation(
    id: string,
    patch: Partial<typeof integrationMarketplaceReservations.$inferInsert>,
  ) {
    const rows = await this.db
      .update(integrationMarketplaceReservations)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(integrationMarketplaceReservations.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async expireReservationsBefore(cutoff: Date) {
    const rows = await this.db
      .update(integrationMarketplaceReservations)
      .set({ status: "EXPIRED", updatedAt: new Date() })
      .where(
        and(
          eq(integrationMarketplaceReservations.status, "ACTIVE"),
          lt(integrationMarketplaceReservations.expiresAt, cutoff),
        ),
      )
      .returning({ id: integrationMarketplaceReservations.id });
    return rows.length;
  }

  async listStaleRunningSyncRuns(cutoff: Date) {
    return this.db
      .select()
      .from(integrationSyncRuns)
      .where(
        and(
          eq(integrationSyncRuns.status, "RUNNING"),
          lt(integrationSyncRuns.updatedAt, cutoff),
        ),
      );
  }

  async deleteExpiredNonces(cutoff: Date) {
    const result = await this.db
      .delete(integrationPartnerNonces)
      .where(lt(integrationPartnerNonces.expiresAt, cutoff));
    return result.count ?? 0;
  }

  async touchSyncRunHeartbeat(syncRunId: string) {
    await this.db
      .update(integrationSyncRuns)
      .set({ updatedAt: new Date() })
      .where(eq(integrationSyncRuns.id, syncRunId));
  }

  async touchCheckpointHeartbeat(checkpointId: string) {
    await this.db
      .update(integrationReconciliationCheckpoints)
      .set({ updatedAt: new Date() })
      .where(eq(integrationReconciliationCheckpoints.id, checkpointId));
  }

  async upsertOrderMapping(input: {
    integrationId: string;
    vendorIntegrationId: string;
    nazdikwalaOrderId: string;
    metadata: Record<string, unknown>;
  }) {
    const existing = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, input.integrationId),
          eq(integrationEntityMappings.entityType, "ORDER"),
          eq(integrationEntityMappings.nazdikwalaOrderId, input.nazdikwalaOrderId),
        ),
      )
      .limit(1);
    if (existing[0]) {
      const rows = await this.db
        .update(integrationEntityMappings)
        .set({
          metadata: input.metadata,
          mappingStatus: "ACTIVE",
          updatedAt: new Date(),
        })
        .where(eq(integrationEntityMappings.id, existing[0].id))
        .returning();
      return rows[0]!;
    }
    const rows = await this.db
      .insert(integrationEntityMappings)
      .values({
        integrationId: input.integrationId,
        vendorIntegrationId: input.vendorIntegrationId,
        entityType: "ORDER",
        nazdikwalaOrderId: input.nazdikwalaOrderId,
        mappingStatus: "ACTIVE",
        metadata: input.metadata,
      })
      .returning();
    return rows[0]!;
  }

  async findOrderMapping(integrationId: string, orderId: string) {
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, integrationId),
          eq(integrationEntityMappings.entityType, "ORDER"),
          eq(integrationEntityMappings.nazdikwalaOrderId, orderId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findInvoiceMapping(integrationId: string, orderId: string) {
    const rows = await this.db
      .select()
      .from(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, integrationId),
          eq(integrationEntityMappings.entityType, "INVOICE_REF"),
          eq(integrationEntityMappings.nazdikwalaOrderId, orderId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async insertInvoiceMapping(input: {
    integrationId: string;
    vendorIntegrationId: string;
    nazdikwalaOrderId: string;
    metadata: Record<string, unknown>;
  }) {
    const rows = await this.db
      .insert(integrationEntityMappings)
      .values({
        integrationId: input.integrationId,
        vendorIntegrationId: input.vendorIntegrationId,
        entityType: "INVOICE_REF",
        nazdikwalaOrderId: input.nazdikwalaOrderId,
        mappingStatus: "ACTIVE",
        metadata: input.metadata,
      })
      .returning();
    return rows[0]!;
  }

  async listReservationsForOrder(orderId: string) {
    return this.db
      .select()
      .from(integrationMarketplaceReservations)
      .where(
        and(
          eq(integrationMarketplaceReservations.orderId, orderId),
          eq(integrationMarketplaceReservations.status, "ACTIVE"),
        ),
      );
  }

  /**
   * Orders of connected shops that changed since Billing Baba was last told
   * about them (or that it has never been told about).
   */
  async listOrdersNeedingBbSync(graceCutoff: Date, limit = 50) {
    const rows = await this.db
      .select({ orderId: orders.id })
      .from(orders)
      .innerJoin(
        vendorIntegrations,
        and(
          eq(vendorIntegrations.vendorId, orders.vendorId),
          eq(vendorIntegrations.provider, "BILLING_BABA"),
          eq(vendorIntegrations.status, "CONNECTED"),
          isNotNull(vendorIntegrations.integrationId),
        ),
      )
      .where(
        and(
          lte(orders.updatedAt, graceCutoff),
          sql`${orders.orderStatus} <> 'INITIATED'`,
          sql`not exists (
            select 1 from ${integrationEntityMappings}
            where ${integrationEntityMappings.nazdikwalaOrderId} = ${orders.id}
              and ${integrationEntityMappings.entityType} = 'ORDER'
              and ${integrationEntityMappings.integrationId} = ${vendorIntegrations.integrationId}
              and (${integrationEntityMappings.metadata} ->> 'synced_order_updated_at')::timestamptz
                >= date_trunc('milliseconds', ${orders.updatedAt})
          )`,
        ),
      )
      .orderBy(desc(orders.updatedAt))
      .limit(limit);
    return rows.map((row) => row.orderId);
  }
}
