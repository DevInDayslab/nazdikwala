import { jsonb,
  boolean,
  index,
  integer,
  numeric,
  pgTable,
  smallint,
  text,
  timestamp,
  uniqueIndex,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import { users } from "./identity.js";
import {
  paymentFlowEnum,
  vendorKindEnum,
  vendorOperationalStatusEnum,
  vendorVerificationStatusEnum,
} from "./enums.js";
import { categories } from "./categories.js";

export type VendorCoverMedia = { type: "IMAGE" | "VIDEO"; url: string };

export const vendors = pgTable("vendors", {
  id: uuid("id").primaryKey().defaultRandom(),
  ownerUserId: uuid("owner_user_id").references(() => users.id),
  name: varchar("name", { length: 255 }).notNull(),
  description: text("description"),
  phone: varchar("phone", { length: 20 }),
  whatsappNumber: varchar("whatsapp_number", { length: 20 }),
  uniqueNazdikwalaId: varchar("unique_nazdikwala_id", { length: 32 })
    .notNull()
    .unique(),
  categoryId: uuid("category_id").references(() => categories.id),
  vendorKind: vendorKindEnum("vendor_kind").notNull().default("SHOP"),
  verificationStatus: vendorVerificationStatusEnum("verification_status")
    .notNull()
    .default("PENDING"),
  operationalStatus: vendorOperationalStatusEnum("operational_status")
    .notNull()
    .default("OPEN"),
  isLateNight: boolean("is_late_night").notNull().default(false),
  ratingAverage: numeric("rating_average", { precision: 3, scale: 2 })
    .notNull()
    .default("0"),
  ratingCount: integer("rating_count").notNull().default(0),
  completedOrdersCount: integer("completed_orders_count").notNull().default(0),
  latitude: numeric("latitude", { precision: 10, scale: 7 }).notNull(),
  longitude: numeric("longitude", { precision: 10, scale: 7 }).notNull(),
  address: text("address"),
  city: varchar("city", { length: 100 }),
  state: varchar("state", { length: 100 }),
  postalCode: varchar("postal_code", { length: 20 }),
  locality: varchar("locality", { length: 100 }),
  imageUrl: text("image_url"),
  coverImageUrl: text("cover_image_url"),
  /** Shop background gallery: photos and short videos, in display order. */
  coverMedia: jsonb("cover_media").$type<VendorCoverMedia[]>(),
  offerLabel: varchar("offer_label", { length: 255 }),
  openTime: varchar("open_time", { length: 20 }),
  closeTime: varchar("close_time", { length: 20 }),
  supportsDelivery: boolean("supports_delivery").notNull().default(true),
  supportsBooking: boolean("supports_booking").notNull().default(false),
  supportsFastDelivery: boolean("supports_fast_delivery").notNull().default(false),
  deliveryFee: numeric("delivery_fee", { precision: 12, scale: 2 })
    .notNull()
    .default("0"),
  fastDeliverySurcharge: numeric("fast_delivery_surcharge", {
    precision: 12,
    scale: 2,
  })
    .notNull()
    .default("0"),
  about: text("about"),
  isSponsored: boolean("is_sponsored").notNull().default(false),
  fssaiLicenseNumber: varchar("fssai_license_number", { length: 14 }),
  customCategoryLabel: varchar("custom_category_label", { length: 255 }),
  supportsAdvanceBooking: boolean("supports_advance_booking")
    .notNull()
    .default(false),
  orderPopupAlertsEnabled: boolean("order_popup_alerts_enabled")
    .notNull()
    .default(true),
  orderInboxNotificationsEnabled: boolean("order_inbox_notifications_enabled")
    .notNull()
    .default(true),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
}, (table) => [
  index("vendors_category_id_idx").on(table.categoryId),
  index("vendors_verification_status_idx").on(table.verificationStatus),
  index("vendors_vendor_kind_idx").on(table.vendorKind),
  index("vendors_lat_lng_idx").on(table.latitude, table.longitude),
  index("vendors_is_late_night_idx").on(table.isLateNight),
  index("vendors_rating_average_idx").on(table.ratingAverage),
]);

export const vendorOperatingHours = pgTable(
  "vendor_operating_hours",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    dayOfWeek: smallint("day_of_week").notNull(),
    opensAt: varchar("opens_at", { length: 5 }).notNull(),
    closesAt: varchar("closes_at", { length: 5 }).notNull(),
    isClosed: boolean("is_closed").notNull().default(false),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("vendor_operating_hours_vendor_day_unique").on(
      table.vendorId,
      table.dayOfWeek,
    ),
    index("vendor_operating_hours_vendor_id_idx").on(table.vendorId),
  ],
);

export const vendorPaymentProfiles = pgTable("vendor_payment_profiles", {
  id: uuid("id").primaryKey().defaultRandom(),
  vendorId: uuid("vendor_id")
    .notNull()
    .references(() => vendors.id, { onDelete: "cascade" })
    .unique(),
  paymentFlow: paymentFlowEnum("payment_flow").notNull().default("RAZORPAY"),
  razorpayAccountReference: varchar("razorpay_account_reference", {
    length: 128,
  }),
  upiId: varchar("upi_id", { length: 128 }),
  upiQrUrl: text("upi_qr_url"),
  isVerified: boolean("is_verified").notNull().default(false),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const vendorDeliveryContacts = pgTable(
  "vendor_delivery_contacts",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    name: varchar("name", { length: 100 }).notNull(),
    phone: varchar("phone", { length: 20 }).notNull(),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("vendor_delivery_contacts_vendor_phone_uidx").on(
      table.vendorId,
      table.phone,
    ),
    index("vendor_delivery_contacts_vendor_id_idx").on(table.vendorId),
  ],
);

export const favorites = pgTable(
  "favorites",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("favorites_user_vendor_unique").on(table.userId, table.vendorId),
  ],
);
