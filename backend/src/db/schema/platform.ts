import { sql } from "drizzle-orm";
import {
  boolean,
  index,
  integer,
  jsonb,
  numeric,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import {
  adCampaignStatusEnum,
  adEventTypeEnum,
  adStatusEnum,
  adTypeEnum,
  integrationProviderEnum,
  integrationStatusEnum,
  localEventStatusEnum,
  reportReasonEnum,
  reportStatusEnum,
  serviceBookingStatusEnum,
} from "./enums.js";
import { notificationTypeEnum } from "./enums.js";
import { products, services } from "./catalog.js";
import { users } from "./identity.js";
import { orders } from "./orders.js";
import { vendors } from "./vendors.js";

export const userDevices = pgTable(
  "user_devices",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    fcmToken: text("fcm_token").notNull(),
    platform: varchar("platform", { length: 32 }).notNull(),
    appVersion: varchar("app_version", { length: 32 }),
    isActive: boolean("is_active").notNull().default(true),
    lastSeenAt: timestamp("last_seen_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("user_devices_user_token_uidx").on(table.userId, table.fcmToken),
    index("user_devices_user_id_idx").on(table.userId),
  ],
);

export const reports = pgTable(
  "reports",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    reporterUserId: uuid("reporter_user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    vendorId: uuid("vendor_id").references(() => vendors.id, {
      onDelete: "set null",
    }),
    productId: uuid("product_id").references(() => products.id, {
      onDelete: "set null",
    }),
    orderId: uuid("order_id").references(() => orders.id, {
      onDelete: "set null",
    }),
    reason: reportReasonEnum("reason").notNull(),
    details: text("details"),
    status: reportStatusEnum("status").notNull().default("PENDING"),
    adminNotes: text("admin_notes"),
    resolvedAt: timestamp("resolved_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("reports_status_idx").on(table.status),
    index("reports_vendor_id_idx").on(table.vendorId),
  ],
);

export const whatsappEvents = pgTable(
  "whatsapp_events",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    externalId: varchar("external_id", { length: 255 }),
    eventType: varchar("event_type", { length: 64 }).notNull(),
    orderId: uuid("order_id").references(() => orders.id, {
      onDelete: "set null",
    }),
    vendorId: uuid("vendor_id").references(() => vendors.id, {
      onDelete: "set null",
    }),
    payload: jsonb("payload"),
    processedAt: timestamp("processed_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("whatsapp_events_external_id_uidx").on(table.externalId),
    index("whatsapp_events_order_id_idx").on(table.orderId),
  ],
);

export const serviceBookings = pgTable(
  "service_bookings",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    serviceId: uuid("service_id")
      .notNull()
      .references(() => services.id, { onDelete: "cascade" }),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    bookingDate: varchar("booking_date", { length: 16 }).notNull(),
    bookingTime: varchar("booking_time", { length: 32 }).notNull(),
    status: serviceBookingStatusEnum("status").notNull().default("REQUESTED"),
    notes: text("notes"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("service_bookings_vendor_id_idx").on(table.vendorId),
    index("service_bookings_user_id_idx").on(table.userId),
  ],
);

export const localEvents = pgTable(
  "local_events",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id").references(() => vendors.id, {
      onDelete: "set null",
    }),
    title: varchar("title", { length: 255 }).notNull(),
    description: text("description"),
    venueName: varchar("venue_name", { length: 255 }),
    address: text("address"),
    latitude: numeric("latitude", { precision: 10, scale: 7 }),
    longitude: numeric("longitude", { precision: 10, scale: 7 }),
    startsAt: timestamp("starts_at", { withTimezone: true }).notNull(),
    endsAt: timestamp("ends_at", { withTimezone: true }),
    imageUrl: text("image_url"),
    status: localEventStatusEnum("status").notNull().default("PUBLISHED"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("local_events_starts_at_idx").on(table.startsAt),
    index("local_events_status_idx").on(table.status),
  ],
);

export const adCampaigns = pgTable(
  "ad_campaigns",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    name: varchar("name", { length: 255 }).notNull(),
    status: adCampaignStatusEnum("status").notNull().default("DRAFT"),
    budgetMinor: integer("budget_minor").notNull(),
    spentMinor: integer("spent_minor").notNull().default(0),
    dailyBudgetMinor: integer("daily_budget_minor"),
    bidAmountMinor: integer("bid_amount_minor").notNull(),
    startsAt: timestamp("starts_at", { withTimezone: true }).notNull(),
    endsAt: timestamp("ends_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("ad_campaigns_vendor_id_idx").on(table.vendorId),
    index("ad_campaigns_status_idx").on(table.status),
    index("ad_campaigns_starts_at_idx").on(table.startsAt),
  ],
);

export const ads = pgTable(
  "ads",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    campaignId: uuid("campaign_id")
      .notNull()
      .references(() => adCampaigns.id, { onDelete: "cascade" }),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    productId: uuid("product_id").references(() => products.id, {
      onDelete: "set null",
    }),
    adType: adTypeEnum("ad_type").notNull(),
    title: varchar("title", { length: 255 }).notNull(),
    imageUrl: text("image_url"),
    status: adStatusEnum("status").notNull().default("ACTIVE"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("ads_campaign_id_idx").on(table.campaignId),
    index("ads_vendor_id_idx").on(table.vendorId),
    index("ads_product_id_idx").on(table.productId),
    index("ads_status_idx").on(table.status),
  ],
);

export const adEvents = pgTable(
  "ad_events",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    adId: uuid("ad_id")
      .notNull()
      .references(() => ads.id, { onDelete: "cascade" }),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    userId: uuid("user_id").references(() => users.id, {
      onDelete: "set null",
    }),
    eventType: adEventTypeEnum("event_type").notNull(),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("ad_events_ad_id_idx").on(table.adId),
    index("ad_events_vendor_id_idx").on(table.vendorId),
    index("ad_events_user_id_idx").on(table.userId),
    index("ad_events_created_at_idx").on(table.createdAt),
  ],
);

export const adminNotificationCampaigns = pgTable(
  "admin_notification_campaigns",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    createdByUserId: uuid("created_by_user_id").references(() => users.id, {
      onDelete: "set null",
    }),
    title: varchar("title", { length: 255 }).notNull(),
    body: text("body").notNull(),
    type: notificationTypeEnum("type").notNull().default("SYSTEM"),
    targetType: varchar("target_type", { length: 32 }).notNull(),
    targetUserIds: jsonb("target_user_ids").$type<string[]>(),
    payload: jsonb("payload").$type<Record<string, unknown>>(),
    status: varchar("status", { length: 32 }).notNull().default("PENDING"),
    recipientCount: integer("recipient_count").notNull().default(0),
    sentCount: integer("sent_count").notNull().default(0),
    failedCount: integer("failed_count").notNull().default(0),
    errorMessage: text("error_message"),
    idempotencyKey: varchar("idempotency_key", { length: 128 }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    completedAt: timestamp("completed_at", { withTimezone: true }),
  },
  (table) => [
    uniqueIndex("admin_notification_campaigns_idempotency_uidx")
      .on(table.idempotencyKey)
      .where(sql`${table.idempotencyKey} is not null`),
    index("admin_notification_campaigns_created_at_idx").on(table.createdAt),
    index("admin_notification_campaigns_status_idx").on(table.status),
  ],
);

export const notificationDeliveries = pgTable(
  "notification_deliveries",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    notificationId: uuid("notification_id"),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    channel: varchar("channel", { length: 32 }).notNull(),
    status: varchar("status", { length: 32 }).notNull(),
    externalId: varchar("external_id", { length: 255 }),
    errorMessage: text("error_message"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [index("notification_deliveries_user_id_idx").on(table.userId)],
);

export const masterProducts = pgTable(
  "master_products",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    name: varchar("name", { length: 255 }).notNull(),
    brand: varchar("brand", { length: 128 }),
    categorySlug: varchar("category_slug", { length: 128 }),
    barcode: varchar("barcode", { length: 64 }),
    imageUrl: text("image_url"),
    description: text("description"),
    suggestedMrp: numeric("suggested_mrp", { precision: 12, scale: 2 }),
    isActive: boolean("is_active").notNull().default(true),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("master_products_name_idx").on(table.name),
    uniqueIndex("master_products_barcode_uidx").on(table.barcode),
  ],
);

export const vendorIntegrations = pgTable(
  "vendor_integrations",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    provider: integrationProviderEnum("provider").notNull(),
    status: integrationStatusEnum("status").notNull().default("PENDING"),
    externalStoreId: varchar("external_store_id", { length: 255 }),
    config: jsonb("config"),
    lastSyncAt: timestamp("last_sync_at", { withTimezone: true }),
    lastError: text("last_error"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("vendor_integrations_vendor_provider_uidx").on(
      table.vendorId,
      table.provider,
    ),
  ],
);
