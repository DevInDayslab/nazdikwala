import {
  index,
  numeric,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
  varchar,
  boolean,
  jsonb,
} from "drizzle-orm/pg-core";

import {
  ledgerAccountTypeEnum,
  settlementStatusEnum,
  subscriptionBillingPeriodEnum,
  subscriptionStatusEnum,
  walletOwnerTypeEnum,
  walletTransactionTypeEnum,
  walletTypeEnum,
} from "./enums.js";
import { users } from "./identity.js";

export const wallets = pgTable(
  "wallets",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    ownerType: walletOwnerTypeEnum("owner_type").notNull(),
    ownerId: uuid("owner_id").notNull(),
    walletType: walletTypeEnum("wallet_type").notNull(),
    currentBalance: numeric("current_balance", { precision: 12, scale: 2 })
      .notNull()
      .default("0.00"),
    currency: varchar("currency", { length: 8 }).notNull().default("INR"),
    status: varchar("status", { length: 32 }).notNull().default("ACTIVE"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("wallets_owner_type_idx").on(
      table.ownerType,
      table.ownerId,
      table.walletType,
    ),
  ],
);

export const walletTransactions = pgTable(
  "wallet_transactions",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    walletId: uuid("wallet_id")
      .notNull()
      .references(() => wallets.id, { onDelete: "cascade" }),
    type: walletTransactionTypeEnum("type").notNull(),
    amount: numeric("amount", { precision: 12, scale: 2 }).notNull(),
    balanceBefore: numeric("balance_before", {
      precision: 12,
      scale: 2,
    }).notNull(),
    balanceAfter: numeric("balance_after", {
      precision: 12,
      scale: 2,
    }).notNull(),
    referenceType: varchar("reference_type", { length: 64 }),
    referenceId: uuid("reference_id"),
    description: text("description"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [index("wallet_transactions_wallet_id_idx").on(table.walletId)],
);

export const ledgerEntries = pgTable(
  "ledger_entries",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    orderId: uuid("order_id"),
    accountType: ledgerAccountTypeEnum("account_type").notNull(),
    accountId: uuid("account_id"),
    entryType: walletTransactionTypeEnum("entry_type").notNull(),
    amount: numeric("amount", { precision: 12, scale: 2 }).notNull(),
    referenceType: varchar("reference_type", { length: 64 }),
    referenceId: uuid("reference_id"),
    description: text("description"),
    settlementId: uuid("settlement_id").references(() => settlements.id),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [index("ledger_entries_reference_idx").on(table.referenceId)],
);

export const walletTopUps = pgTable(
  "wallet_top_ups",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    walletId: uuid("wallet_id")
      .notNull()
      .references(() => wallets.id, { onDelete: "cascade" }),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    amount: numeric("amount", { precision: 12, scale: 2 }).notNull(),
    currency: varchar("currency", { length: 8 }).notNull().default("INR"),
    providerOrderId: varchar("provider_order_id", { length: 128 }).notNull(),
    status: varchar("status", { length: 32 }).notNull().default("PENDING"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    uniqueIndex("wallet_top_ups_provider_order_id_idx").on(table.providerOrderId),
    index("wallet_top_ups_user_id_idx").on(table.userId),
  ],
);

export const subscriptionPlans = pgTable("subscription_plans", {
  id: uuid("id").primaryKey().defaultRandom(),
  name: varchar("name", { length: 128 }).notNull(),
  description: text("description"),
  price: numeric("price", { precision: 12, scale: 2 }).notNull(),
  billingPeriod: subscriptionBillingPeriodEnum("billing_period").notNull(),
  features: jsonb("features").$type<string[]>().notNull().default([]),
  isActive: boolean("is_active").notNull().default(true),
  providerPlanId: varchar("provider_plan_id", { length: 128 }),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const subscriptions = pgTable(
  "subscriptions",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    planId: uuid("plan_id")
      .notNull()
      .references(() => subscriptionPlans.id),
    status: subscriptionStatusEnum("status").notNull().default("PENDING"),
    startsAt: timestamp("starts_at", { withTimezone: true }),
    expiresAt: timestamp("expires_at", { withTimezone: true }),
    provider: varchar("provider", { length: 32 }).notNull().default("RAZORPAY"),
    providerSubscriptionId: varchar("provider_subscription_id", {
      length: 128,
    }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("subscriptions_user_id_idx").on(table.userId),
    uniqueIndex("subscriptions_provider_subscription_id_idx").on(
      table.providerSubscriptionId,
    ),
  ],
);

export const settlements = pgTable(
  "settlements",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    beneficiaryType: varchar("beneficiary_type", { length: 32 }).notNull(),
    beneficiaryId: uuid("beneficiary_id").notNull(),
    amount: numeric("amount", { precision: 12, scale: 2 }).notNull(),
    currency: varchar("currency", { length: 8 }).notNull().default("INR"),
    provider: varchar("provider", { length: 32 }).notNull().default("MANUAL"),
    providerReference: varchar("provider_reference", { length: 128 }),
    status: settlementStatusEnum("status").notNull().default("PENDING"),
    initiatedAt: timestamp("initiated_at", { withTimezone: true }),
    completedAt: timestamp("completed_at", { withTimezone: true }),
    failedAt: timestamp("failed_at", { withTimezone: true }),
    notes: text("notes"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (table) => [
    index("settlements_beneficiary_idx").on(
      table.beneficiaryType,
      table.beneficiaryId,
    ),
  ],
);
