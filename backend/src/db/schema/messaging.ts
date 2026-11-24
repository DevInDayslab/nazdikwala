import {
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from "drizzle-orm/pg-core";

import { users } from "./identity.js";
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
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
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
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});
