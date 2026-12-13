import {
  boolean,
  index,
  integer,
  numeric,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";
import { sql } from "drizzle-orm";

import { vendors } from "./vendors.js";
import { categories } from "./categories.js";
import { jobStatusEnum } from "./enums.js";

export const catalogSections = pgTable(
  "catalog_sections",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    name: varchar("name", { length: 255 }).notNull(),
    slug: varchar("slug", { length: 128 }).notNull(),
    description: text("description"),
    imageUrl: text("image_url"),
    sortOrder: integer("sort_order").notNull().default(0),
    isActive: boolean("is_active").notNull().default(true),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("catalog_sections_vendor_slug_unique").on(
      table.vendorId,
      table.slug,
    ),
    index("catalog_sections_vendor_id_idx").on(table.vendorId),
  ],
);

export const products = pgTable("products", {
  id: uuid("id").primaryKey().defaultRandom(),
  vendorId: uuid("vendor_id")
    .notNull()
    .references(() => vendors.id, { onDelete: "cascade" }),
  categoryId: uuid("category_id").references(() => categories.id),
  catalogSectionId: uuid("catalog_section_id").references(
    () => catalogSections.id,
    { onDelete: "set null" },
  ),
  name: varchar("name", { length: 255 }).notNull(),
  description: text("description"),
  subtitle: varchar("subtitle", { length: 255 }),
  imageUrl: text("image_url"),
  galleryUrls: text("gallery_urls").array(),
  price: numeric("price", { precision: 12, scale: 2 }).notNull(),
  mrp: numeric("mrp", { precision: 12, scale: 2 }).notNull(),
  quantityLabel: varchar("quantity_label", { length: 64 }),
  supportsPickup: boolean("supports_pickup").notNull().default(true),
  supportsDelivery: boolean("supports_delivery").notNull().default(true),
  deliveryFee: numeric("delivery_fee", { precision: 12, scale: 2 })
    .notNull()
    .default("0"),
  isAvailable: boolean("is_available").notNull().default(true),
  isActive: boolean("is_active").notNull().default(true),
  isVeg: boolean("is_veg"),
  ratingAverage: numeric("rating_average", { precision: 3, scale: 2 })
    .notNull()
    .default("0"),
  reviewCount: integer("review_count").notNull().default(0),
  returnPolicyLabel: varchar("return_policy_label", { length: 128 }),
  information: text("information"),
  masterProductId: uuid("master_product_id"),
  needsReview: boolean("needs_review").notNull().default(false),
  requiresPreparation: boolean("requires_preparation").notNull().default(true),
  /** Share-link code; unique index in migration 0049. */
  shortCode: varchar("short_code", { length: 8 })
    .notNull()
    .default(sql`gloxal_short_code()`),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
},
(table) => [
  index("products_vendor_id_idx").on(table.vendorId),
  index("products_needs_review_idx").on(table.needsReview),
],
);

export const inventory = pgTable(
  "inventory",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    productId: uuid("product_id")
      .notNull()
      .references(() => products.id, { onDelete: "cascade" })
      .unique(),
    quantity: integer("quantity"),
    availableToSellQuantity: numeric("available_to_sell_quantity", {
      precision: 18,
      scale: 4,
    }),
    bbBaseUnit: varchar("bb_base_unit", { length: 64 }),
    availabilityComputedAt: timestamp("availability_computed_at", {
      withTimezone: true,
    }),
    availabilityStaleAfter: timestamp("availability_stale_after", {
      withTimezone: true,
    }),
    isAvailable: boolean("is_available").notNull().default(true),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [index("inventory_product_id_idx").on(table.productId)],
);

export const productPriceHistory = pgTable(
  "product_price_history",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    productId: uuid("product_id")
      .notNull()
      .references(() => products.id, { onDelete: "cascade" }),
    price: numeric("price", { precision: 12, scale: 2 }).notNull(),
    mrp: numeric("mrp", { precision: 12, scale: 2 }).notNull(),
    effectiveFrom: timestamp("effective_from", { withTimezone: true })
      .notNull()
      .defaultNow(),
    effectiveTo: timestamp("effective_to", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("product_price_history_product_id_idx").on(table.productId),
    index("product_price_history_effective_from_idx").on(table.effectiveFrom),
  ],
);

export const productHighlights = pgTable("product_highlights", {
  id: uuid("id").primaryKey().defaultRandom(),
  productId: uuid("product_id")
    .notNull()
    .references(() => products.id, { onDelete: "cascade" }),
  label: varchar("label", { length: 128 }).notNull(),
  value: varchar("value", { length: 255 }).notNull(),
});

export const services = pgTable("services", {
  id: uuid("id").primaryKey().defaultRandom(),
  vendorId: uuid("vendor_id")
    .notNull()
    .references(() => vendors.id, { onDelete: "cascade" }),
  categoryId: uuid("category_id").references(() => categories.id),
  catalogSectionId: uuid("catalog_section_id").references(
    () => catalogSections.id,
    { onDelete: "set null" },
  ),
  name: varchar("name", { length: 255 }).notNull(),
  description: text("description"),
  price: numeric("price", { precision: 12, scale: 2 }).notNull(),
  durationMinutes: integer("duration_minutes"),
  imageUrl: text("image_url"),
  isAvailable: boolean("is_available").notNull().default(true),
  isActive: boolean("is_active").notNull().default(true),
  needsReview: boolean("needs_review").notNull().default(false),
  sortOrder: integer("sort_order").notNull().default(0),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
},
(table) => [index("services_needs_review_idx").on(table.needsReview)],
);

export const jobs = pgTable("jobs", {
  id: uuid("id").primaryKey().defaultRandom(),
  vendorId: uuid("vendor_id")
    .notNull()
    .references(() => vendors.id, { onDelete: "cascade" }),
  categoryId: uuid("category_id").references(() => categories.id),
  title: varchar("title", { length: 255 }).notNull(),
  description: text("description"),
  employmentType: varchar("employment_type", { length: 64 }),
  salaryMin: numeric("salary_min", { precision: 12, scale: 2 }),
  salaryMax: numeric("salary_max", { precision: 12, scale: 2 }),
  location: text("location"),
  latitude: numeric("latitude", { precision: 10, scale: 7 }),
  longitude: numeric("longitude", { precision: 10, scale: 7 }),
  isBoosted: boolean("is_boosted").notNull().default(false),
  status: jobStatusEnum("status").notNull().default("ACTIVE"),
  expiresAt: timestamp("expires_at", { withTimezone: true }),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const restockRequests = pgTable("restock_requests", {
  id: uuid("id").primaryKey().defaultRandom(),
  userId: uuid("user_id").notNull(),
  vendorId: uuid("vendor_id")
    .notNull()
    .references(() => vendors.id, { onDelete: "cascade" }),
  productId: uuid("product_id")
    .notNull()
    .references(() => products.id, { onDelete: "cascade" }),
  status: varchar("status", { length: 32 }).notNull().default("REQUESTED"),
  requestedAt: timestamp("requested_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});
