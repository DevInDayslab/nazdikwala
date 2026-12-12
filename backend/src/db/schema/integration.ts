import { sql } from "drizzle-orm";
import {
  boolean,
  index,
  integer,
  jsonb,
  numeric,
  pgTable,
  smallint,
  text,
  timestamp,
  uniqueIndex,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import { products } from "./catalog.js";
import {
  integrationEntityTypeEnum,
  integrationEventApplyStatusEnum,
  integrationMappingStatusEnum,
  integrationMatchMethodEnum,
  integrationOutboundKindEnum,
  integrationOutboundStatusEnum,
  integrationReconcilePhaseEnum,
  integrationReservationStatusEnum,
  integrationSyncRunStatusEnum,
  integrationSyncRunTypeEnum,
} from "./enums.js";
import { vendors } from "./vendors.js";
import { vendorIntegrations } from "./platform.js";

export const integrationEntityMappings = pgTable(
  "integration_entity_mappings",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").notNull(),
    vendorIntegrationId: uuid("vendor_integration_id")
      .notNull()
      .references(() => vendorIntegrations.id, { onDelete: "cascade" }),
    entityType: integrationEntityTypeEnum("entity_type").notNull(),
    nazdikwalaProductId: uuid("nazdikwala_product_id").references(
      () => products.id,
      { onDelete: "cascade" },
    ),
    nazdikwalaOrderId: uuid("nazdikwala_order_id"),
    billingBabaItemId: uuid("billing_baba_item_id"),
    mappingStatus: integrationMappingStatusEnum("mapping_status").notNull(),
    matchMethod: integrationMatchMethodEnum("match_method"),
    metadata: jsonb("metadata").notNull().default({}),
    matchedAt: timestamp("matched_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("integration_entity_mappings_nw_product_uidx")
      .on(table.integrationId, table.entityType, table.nazdikwalaProductId)
      .where(
        sql`${table.entityType} = 'PRODUCT_ITEM' and ${table.nazdikwalaProductId} is not null`,
      ),
    uniqueIndex("integration_entity_mappings_bb_item_active_uidx")
      .on(table.integrationId, table.entityType, table.billingBabaItemId)
      .where(
        sql`${table.entityType} = 'PRODUCT_ITEM' and ${table.billingBabaItemId} is not null and ${table.mappingStatus} = 'ACTIVE'`,
      ),
    index("integration_entity_mappings_status_idx").on(
      table.integrationId,
      table.entityType,
      table.mappingStatus,
    ),
    index("integration_entity_mappings_integration_idx").on(table.integrationId),
  ],
);

export const integrationSyncRuns = pgTable(
  "integration_sync_runs",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").notNull(),
    vendorIntegrationId: uuid("vendor_integration_id")
      .notNull()
      .references(() => vendorIntegrations.id, { onDelete: "cascade" }),
    runType: integrationSyncRunTypeEnum("run_type").notNull(),
    status: integrationSyncRunStatusEnum("status").notNull(),
    entityType: integrationEntityTypeEnum("entity_type").notNull(),
    phase: integrationReconcilePhaseEnum("phase").notNull(),
    counters: jsonb("counters").notNull().default({
      linked: 0,
      created: 0,
      conflicts: 0,
      failed: 0,
    }),
    percentComplete: smallint("percent_complete").notNull().default(0),
    errorMessage: text("error_message"),
    startedAt: timestamp("started_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    completedAt: timestamp("completed_at", { withTimezone: true }),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("integration_sync_runs_running_uidx")
      .on(table.integrationId)
      .where(sql`${table.status} = 'RUNNING'`),
    index("integration_sync_runs_integration_idx").on(
      table.integrationId,
      table.runType,
      table.status,
    ),
  ],
);

export const integrationReconciliationCheckpoints = pgTable(
  "integration_reconciliation_checkpoints",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    syncRunId: uuid("sync_run_id")
      .notNull()
      .references(() => integrationSyncRuns.id, { onDelete: "cascade" }),
    entityType: integrationEntityTypeEnum("entity_type").notNull(),
    phase: integrationReconcilePhaseEnum("phase").notNull(),
    nwProductCursor: text("nw_product_cursor"),
    bbCatalogCursor: text("bb_catalog_cursor"),
    bbItemsIndexed: boolean("bb_items_indexed").notNull().default(false),
    entityMappingCursor: text("entity_mapping_cursor"),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("integration_reconciliation_checkpoints_run_uidx").on(
      table.syncRunId,
      table.entityType,
      table.phase,
    ),
  ],
);

export const integrationEvents = pgTable(
  "integration_events",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").notNull(),
    eventId: uuid("event_id").notNull(),
    eventType: varchar("event_type", { length: 128 }).notNull(),
    direction: varchar("direction", { length: 16 }).notNull().default("INBOUND"),
    echoSuppressKey: varchar("echo_suppress_key", { length: 128 }),
    originSystem: varchar("origin_system", { length: 32 }),
    originRevision: text("origin_revision"),
    entityMappingId: uuid("entity_mapping_id"),
    applyStatus: integrationEventApplyStatusEnum("apply_status")
      .notNull()
      .default("RECEIVED"),
    payload: jsonb("payload").notNull().default({}),
    errorCode: varchar("error_code", { length: 64 }),
    retryable: boolean("retryable"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    processedAt: timestamp("processed_at", { withTimezone: true }),
  },
  (table) => [
    uniqueIndex("integration_events_dedup_uidx").on(
      table.integrationId,
      table.eventId,
    ),
    index("integration_events_echo_uidx").on(
      table.integrationId,
      table.echoSuppressKey,
    ),
  ],
);

export const integrationOutboundDeliveries = pgTable(
  "integration_outbound_deliveries",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").notNull(),
    vendorIntegrationId: uuid("vendor_integration_id")
      .notNull()
      .references(() => vendorIntegrations.id, { onDelete: "cascade" }),
    kind: integrationOutboundKindEnum("kind").notNull(),
    idempotencyKey: varchar("idempotency_key", { length: 128 }).notNull(),
    movementIntentId: uuid("movement_intent_id"),
    payload: jsonb("payload").notNull(),
    status: integrationOutboundStatusEnum("status").notNull().default("PENDING"),
    attempts: smallint("attempts").notNull().default(0),
    nextRetryAt: timestamp("next_retry_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    lastErrorCode: varchar("last_error_code", { length: 64 }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("integration_outbound_idempotency_uidx").on(
      table.integrationId,
      table.kind,
      table.idempotencyKey,
    ),
    uniqueIndex("integration_outbound_movement_uidx")
      .on(table.integrationId, table.movementIntentId)
      .where(sql`${table.movementIntentId} is not null`),
    index("integration_outbound_pending_idx")
      .on(table.status, table.nextRetryAt)
      .where(sql`${table.status} = 'PENDING'`),
  ],
);

export const integrationMarketplaceReservations = pgTable(
  "integration_marketplace_reservations",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").notNull(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    productId: uuid("product_id")
      .notNull()
      .references(() => products.id, { onDelete: "cascade" }),
    quantity: numeric("quantity", { precision: 18, scale: 4 }).notNull(),
    orderId: uuid("order_id"),
    status: integrationReservationStatusEnum("status")
      .notNull()
      .default("ACTIVE"),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
    idempotencyKey: varchar("idempotency_key", { length: 128 }).notNull(),
    movementIntentSentAt: timestamp("movement_intent_sent_at", {
      withTimezone: true,
    }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("integration_reservations_idempotency_uidx").on(
      table.integrationId,
      table.idempotencyKey,
    ),
    index("integration_reservations_product_active_idx")
      .on(table.integrationId, table.productId, table.status)
      .where(sql`${table.status} = 'ACTIVE'`),
  ],
);
