import {
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import { users } from "./identity.js";
import { classifiedListings } from "./listings.js";
import { orders } from "./orders.js";
import { vendors } from "./vendors.js";
import { messageSenderRoleEnum } from "./enums.js";

export const conversations = pgTable(
  "conversations",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    customerUserId: uuid("customer_user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    /** 'shop' (customer and vendor) or 'p2p' (two customers). */
    type: varchar("type", { length: 8 }).notNull().default("shop"),
    vendorId: uuid("vendor_id").references(() => vendors.id, {
      onDelete: "cascade",
    }),
    /**
     * P2P only. [customerUserId] is the smaller of the two ids, so a pair has
     * one thread; the vendor read and block columns belong to this user.
     */
    peerUserId: uuid("peer_user_id").references(() => users.id, {
      onDelete: "cascade",
    }),
    activeListingId: uuid("active_listing_id").references(
      () => classifiedListings.id,
      { onDelete: "set null" },
    ),
    orderId: uuid("order_id").references(() => orders.id, {
      onDelete: "set null",
    }),
    lastMessagePreview: text("last_message_preview"),
    lastMessageAt: timestamp("last_message_at", { withTimezone: true }),
    customerLastReadAt: timestamp("customer_last_read_at", {
      withTimezone: true,
    }),
    vendorLastReadAt: timestamp("vendor_last_read_at", { withTimezone: true }),
    blockedByCustomerAt: timestamp("blocked_by_customer_at", {
      withTimezone: true,
    }),
    blockedByVendorAt: timestamp("blocked_by_vendor_at", {
      withTimezone: true,
    }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => ({
    customerVendorUnique: uniqueIndex("conversations_customer_vendor_uidx").on(
      table.customerUserId,
      table.vendorId,
    ),
  }),
);

export const messages = pgTable("messages", {
  id: uuid("id").primaryKey().defaultRandom(),
  conversationId: uuid("conversation_id")
    .notNull()
    .references(() => conversations.id, { onDelete: "cascade" }),
  senderUserId: uuid("sender_user_id").references(() => users.id, {
    onDelete: "set null",
  }),
  senderRole: messageSenderRoleEnum("sender_role").notNull(),
  body: text("body").notNull(),
  messageType: varchar("message_type", { length: 16 }).notNull().default("text"),
  listingId: uuid("listing_id").references(() => classifiedListings.id, {
    onDelete: "set null",
  }),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});
