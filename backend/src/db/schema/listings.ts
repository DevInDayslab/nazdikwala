import { sql } from "drizzle-orm";
import {
  boolean,
  doublePrecision,
  integer,
  jsonb,
  pgEnum,
  pgTable,
  primaryKey,
  text,
  timestamp,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import { users } from "./identity.js";

export const listingStatusEnum = pgEnum("listing_status", [
  "active",
  "sold",
  "expired",
  "under_review",
  "removed",
]);

export const classifiedListings = pgTable("classified_listings", {
  id: uuid("id").primaryKey().defaultRandom(),
  shortCode: varchar("short_code", { length: 8 })
    .notNull()
    .default(sql`gloxal_short_code()`),
  sellerId: uuid("seller_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  title: varchar("title", { length: 80 }).notNull(),
  description: text("description").notNull(),
  category: varchar("category", { length: 32 }).notNull(),
  condition: varchar("condition", { length: 16 }).notNull(),
  price: integer("price").notNull(),
  isFree: boolean("is_free").notNull().default(false),
  images: jsonb("images").$type<string[]>().notNull(),
  locality: varchar("locality", { length: 120 }).notNull(),
  pincode: varchar("pincode", { length: 10 }),
  latitude: doublePrecision("latitude").notNull(),
  longitude: doublePrecision("longitude").notNull(),
  status: listingStatusEnum("status").notNull().default("active"),
  reportCount: integer("report_count").notNull().default(0),
  expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const userBlocks = pgTable(
  "user_blocks",
  {
    blockerId: uuid("blocker_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    blockedId: uuid("blocked_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [primaryKey({ columns: [table.blockerId, table.blockedId] })],
);
