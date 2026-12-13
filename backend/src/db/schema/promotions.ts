import {
  boolean,
  integer,
  numeric,
  pgTable,
  timestamp,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import { users } from "./identity.js";
import { orders } from "./orders.js";
import { vendors } from "./vendors.js";
import {
  couponDiscountTypeEnum,
  couponFundingSourceEnum,
} from "./enums.js";

export const coupons = pgTable("coupons", {
  id: uuid("id").primaryKey().defaultRandom(),
  vendorId: uuid("vendor_id").references(() => vendors.id, {
    onDelete: "cascade",
  }),
  code: varchar("code", { length: 64 }).notNull().unique(),
  fundingSource: couponFundingSourceEnum("funding_source").notNull(),
  discountType: couponDiscountTypeEnum("discount_type").notNull(),
  discountValue: numeric("discount_value", { precision: 12, scale: 2 }).notNull(),
  maximumDiscount: numeric("maximum_discount", { precision: 12, scale: 2 }),
  minimumOrderValue: numeric("minimum_order_value", {
    precision: 12,
    scale: 2,
  }),
  usageLimit: integer("usage_limit"),
  perUserLimit: integer("per_user_limit"),
  startsAt: timestamp("starts_at", { withTimezone: true }),
  expiresAt: timestamp("expires_at", { withTimezone: true }),
  isActive: boolean("is_active").notNull().default(true),
  label: varchar("label", { length: 128 }),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const couponRedemptions = pgTable("coupon_redemptions", {
  id: uuid("id").primaryKey().defaultRandom(),
  couponId: uuid("coupon_id")
    .notNull()
    .references(() => coupons.id, { onDelete: "cascade" }),
  userId: uuid("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  orderId: uuid("order_id").references(() => orders.id, { onDelete: "cascade" }),
  discountAmount: numeric("discount_amount", { precision: 12, scale: 2 })
    .notNull(),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

/** Gloxal's own home carousel promos, managed from the admin panel. */
export const homeBanners = pgTable("home_banners", {
  id: uuid("id").primaryKey().defaultRandom(),
  title: varchar("title", { length: 120 }).notNull(),
  imageUrl: varchar("image_url", { length: 2048 }).notNull(),
  backgroundColor: varchar("background_color", { length: 7 }).notNull(),
  link: varchar("link", { length: 255 }),
  sortOrder: integer("sort_order").notNull().default(0),
  isActive: boolean("is_active").notNull().default(true),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});
