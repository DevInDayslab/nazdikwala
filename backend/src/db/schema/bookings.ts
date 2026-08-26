import {
  date,
  integer,
  pgTable,
  text,
  timestamp,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

import {
  jobApplicationStatusEnum,
  tableBookingStatusEnum,
} from "./enums.js";
import { jobs } from "./catalog.js";
import { users } from "./identity.js";
import { vendors } from "./vendors.js";

export const tableBookings = pgTable("table_bookings", {
  id: uuid("id").primaryKey().defaultRandom(),
  vendorId: uuid("vendor_id")
    .notNull()
    .references(() => vendors.id, { onDelete: "cascade" }),
  userId: uuid("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  bookingDate: date("booking_date").notNull(),
  bookingTime: varchar("booking_time", { length: 32 }).notNull(),
  guestCount: integer("guest_count").notNull(),
  status: tableBookingStatusEnum("status").notNull().default("REQUESTED"),
  estimatedAmountMinor: integer("estimated_amount_minor"),
  notes: text("notes"),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const jobApplications = pgTable("job_applications", {
  id: uuid("id").primaryKey().defaultRandom(),
  jobId: uuid("job_id")
    .notNull()
    .references(() => jobs.id, { onDelete: "cascade" }),
  userId: uuid("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  message: text("message"),
  status: jobApplicationStatusEnum("status").notNull().default("SUBMITTED"),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});
