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
  integrationLinkHealthEnum,
  integrationProviderEnum,
  integrationStatusEnum,
  localEventStatusEnum,
  eventTicketStatusEnum,
  masterProductKindEnum,
  masterProductRequestStatusEnum,
  reportReasonEnum,
  reportStatusEnum,
  serviceBookingStatusEnum,
} from "./enums.js";
import { jobs, products, services } from "./catalog.js";
import { categories } from "./categories.js";
import { users } from "./identity.js";
import { orders } from "./orders.js";
import { vendors } from "./vendors.js";

import { classifiedListings } from "./listings.js";
import { conversations } from "./messaging.js";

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
    reportedUserId: uuid("reported_user_id").references(() => users.id, {
      onDelete: "set null",
    }),
    listingId: uuid("listing_id").references(() => classifiedListings.id, {
      onDelete: "set null",
    }),
    conversationId: uuid("conversation_id").references(() => conversations.id, {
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
    index("reports_reported_user_id_idx").on(table.reportedUserId),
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
    ticketPriceMinor: integer("ticket_price_minor").notNull().default(10000),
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

export const eventTickets = pgTable(
  "event_tickets",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    eventId: uuid("event_id")
      .notNull()
      .references(() => localEvents.id, { onDelete: "cascade" }),
    quantity: integer("quantity").notNull().default(1),
    purchaseId: uuid("purchase_id").notNull(),
    ticketCode: varchar("ticket_code", { length: 32 }).notNull(),
    status: eventTicketStatusEnum("status").notNull().default("PENDING"),
    amount: numeric("amount", { precision: 12, scale: 2 }).notNull(),
    providerOrderId: varchar("provider_order_id", { length: 128 }),
    providerPaymentId: varchar("provider_payment_id", { length: 128 }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("event_tickets_code_uidx").on(table.ticketCode),
    index("event_tickets_user_id_idx").on(table.userId),
    index("event_tickets_event_id_idx").on(table.eventId),
    index("event_tickets_provider_order_idx").on(table.providerOrderId),
    index("event_tickets_purchase_id_idx").on(table.purchaseId),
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
    categoryId: uuid("category_id").references(() => categories.id, {
      onDelete: "set null",
    }),
    jobId: uuid("job_id").references(() => jobs.id, {
      onDelete: "set null",
    }),
    adType: adTypeEnum("ad_type").notNull(),
    title: varchar("title", { length: 255 }).notNull(),
    imageUrl: text("image_url"),
    design: jsonb("design").$type<Record<string, string>>(),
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
    index("ads_category_id_idx").on(table.categoryId),
    index("ads_job_id_idx").on(table.jobId),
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
    placement: varchar("placement", { length: 32 }),
    clearingPriceMinor: integer("clearing_price_minor"),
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
    sku: varchar("sku", { length: 128 }),
    name: varchar("name", { length: 255 }).notNull(),
    brand: varchar("brand", { length: 128 }),
    categorySlug: varchar("category_slug", { length: 128 }),
    section: varchar("section", { length: 128 }),
    quantityLabel: varchar("quantity_label", { length: 64 }),
    kind: masterProductKindEnum("kind").notNull().default("product"),
    barcode: varchar("barcode", { length: 64 }),
    imageUrl: text("image_url"),
    description: text("description"),
    suggestedMrp: numeric("suggested_mrp", { precision: 12, scale: 2 }),
    isVeg: boolean("is_veg"),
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
    index("master_products_category_slug_idx").on(table.categorySlug),
    uniqueIndex("master_products_barcode_uidx").on(table.barcode),
    uniqueIndex("master_products_sku_uidx").on(table.sku),
  ],
);

export const masterProductRequests = pgTable(
  "master_product_requests",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    requestedByUserId: uuid("requested_by_user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    vendorId: uuid("vendor_id").references(() => vendors.id, {
      onDelete: "set null",
    }),
    name: varchar("name", { length: 255 }).notNull(),
    description: text("description").notNull(),
    mrp: numeric("mrp", { precision: 12, scale: 2 }).notNull(),
    imageUrl: text("image_url"),
    categorySlug: varchar("category_slug", { length: 128 }),
    status: masterProductRequestStatusEnum("status")
      .notNull()
      .default("PENDING"),
    adminNotes: text("admin_notes"),
    masterProductId: uuid("master_product_id").references(
      () => masterProducts.id,
      { onDelete: "set null" },
    ),
    reviewedAt: timestamp("reviewed_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("master_product_requests_status_idx").on(table.status),
    index("master_product_requests_user_idx").on(table.requestedByUserId),
  ],
);

export const integrationPartnerNonces = pgTable(
  "integration_partner_nonces",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").notNull(),
    nonce: varchar("nonce", { length: 128 }).notNull(),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("integration_partner_nonces_uidx").on(
      table.integrationId,
      table.nonce,
    ),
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
    integrationId: uuid("integration_id"),
    billingBabaBusinessId: uuid("billing_baba_business_id"),
    externalStoreId: varchar("external_store_id", { length: 255 }),
    settings: jsonb("settings").notNull().default({}),
    outboundPartnerSecretCiphertext: text("outbound_partner_secret_ciphertext"),
    outboundPartnerSecretPreviousCiphertext: text(
      "outbound_partner_secret_previous_ciphertext",
    ),
    outboundPartnerSecretRotatedAt: timestamp(
      "outbound_partner_secret_rotated_at",
      { withTimezone: true },
    ),
    outboundPartnerSecretRevokedAt: timestamp(
      "outbound_partner_secret_revoked_at",
      { withTimezone: true },
    ),
    inboundPartnerSecretCiphertext: text("inbound_partner_secret_ciphertext"),
    inboundPartnerSecretPreviousCiphertext: text(
      "inbound_partner_secret_previous_ciphertext",
    ),
    inboundPartnerSecretRotatedAt: timestamp("inbound_partner_secret_rotated_at", {
      withTimezone: true,
    }),
    inboundPartnerSecretRevokedAt: timestamp("inbound_partner_secret_revoked_at", {
      withTimezone: true,
    }),
    linkHealth: integrationLinkHealthEnum("link_health").default("ok"),
    lastEventAt: timestamp("last_event_at", { withTimezone: true }),
    linkedAt: timestamp("linked_at", { withTimezone: true }),
    lastBbContactAt: timestamp("last_bb_contact_at", { withTimezone: true }),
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
    uniqueIndex("vendor_integrations_integration_id_uidx")
      .on(table.integrationId)
      .where(sql`${table.integrationId} is not null`),
    uniqueIndex("vendor_integrations_bb_business_connected_uidx")
      .on(table.billingBabaBusinessId)
      .where(
        sql`${table.status} = 'CONNECTED' and ${table.billingBabaBusinessId} is not null`,
      ),
  ],
);
