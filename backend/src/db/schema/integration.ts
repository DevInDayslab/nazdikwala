import { sql } from "drizzle-orm";
import {
  boolean,
  index,
  integer,
  jsonb,
  pgTable,
  smallint,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from "drizzle-orm/pg-core";

import { products } from "./catalog.js";
import {
  integrationEntityTypeEnum,
  integrationMappingStatusEnum,
  integrationMatchMethodEnum,
  integrationReconcilePhaseEnum,
  integrationSyncRunStatusEnum,
  integrationSyncRunTypeEnum,
} from "./enums.js";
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
