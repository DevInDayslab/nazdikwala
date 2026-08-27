import {
  index,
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
  deliveryPartnerAvailabilityStatusEnum,
  deliveryPartnerVerificationStatusEnum,
  deliveryStatusEnum,
  deliveryTypeEnum,
} from "./enums.js";
import { users } from "./identity.js";
import { orders } from "./orders.js";

export const deliveryPartners = pgTable(
  "delivery_partners",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    verificationStatus: deliveryPartnerVerificationStatusEnum(
      "verification_status",
    )
      .notNull()
      .default("PENDING"),
    availabilityStatus: deliveryPartnerAvailabilityStatusEnum(
      "availability_status",
    )
      .notNull()
      .default("OFFLINE"),
    phone: varchar("phone", { length: 20 }).notNull(),
    name: varchar("name", { length: 255 }),
    vehicleType: varchar("vehicle_type", { length: 64 }),
    cashInHand: numeric("cash_in_hand", { precision: 12, scale: 2 })
      .notNull()
      .default("0.00"),
    cashLimit: numeric("cash_limit", { precision: 12, scale: 2 })
      .notNull()
      .default("10000.00"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("delivery_partners_user_id_uidx").on(table.userId),
    index("delivery_partners_availability_idx").on(table.availabilityStatus),
  ],
);

export const deliveries = pgTable(
  "deliveries",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    orderId: uuid("order_id")
      .notNull()
      .references(() => orders.id, { onDelete: "cascade" }),
    deliveryPartnerId: uuid("delivery_partner_id").references(
      () => deliveryPartners.id,
      { onDelete: "set null" },
    ),
    deliveryType: deliveryTypeEnum("delivery_type").notNull().default("PLATFORM"),
    pickupAddress: jsonb("pickup_address"),
    dropoffAddress: jsonb("dropoff_address"),
    status: deliveryStatusEnum("status").notNull().default("PENDING_ASSIGNMENT"),
    failureReason: text("failure_reason"),
    assignedAt: timestamp("assigned_at", { withTimezone: true }),
    acceptedAt: timestamp("accepted_at", { withTimezone: true }),
    pickedUpAt: timestamp("picked_up_at", { withTimezone: true }),
    deliveredAt: timestamp("delivered_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("deliveries_order_id_idx").on(table.orderId),
    index("deliveries_partner_id_idx").on(table.deliveryPartnerId),
    index("deliveries_status_idx").on(table.status),
  ],
);

export const deliveryStatusHistory = pgTable(
  "delivery_status_history",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    deliveryId: uuid("delivery_id")
      .notNull()
      .references(() => deliveries.id, { onDelete: "cascade" }),
    fromStatus: deliveryStatusEnum("from_status"),
    toStatus: deliveryStatusEnum("to_status").notNull(),
    changedByUserId: uuid("changed_by_user_id"),
    metadata: jsonb("metadata"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [index("delivery_status_history_delivery_id_idx").on(table.deliveryId)],
);
