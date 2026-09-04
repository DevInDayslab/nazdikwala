DO $$ BEGIN
  CREATE TYPE "wallet_owner_type" AS ENUM('USER', 'VENDOR', 'DELIVERY_PARTNER');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "wallet_type" AS ENUM('CUSTOMER', 'VENDOR', 'DELIVERY_PARTNER', 'AD');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "wallet_transaction_type" AS ENUM('CREDIT', 'DEBIT', 'ADJUSTMENT', 'REFUND', 'SETTLEMENT');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "ledger_account_type" AS ENUM('PLATFORM', 'VENDOR', 'DELIVERY_PARTNER', 'CUSTOMER');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "subscription_billing_period" AS ENUM('MONTHLY', 'YEARLY');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "subscription_status" AS ENUM('ACTIVE', 'CANCELLED', 'EXPIRED', 'PENDING');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "wallets" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "owner_type" "wallet_owner_type" NOT NULL,
  "owner_id" uuid NOT NULL,
  "wallet_type" "wallet_type" NOT NULL,
  "current_balance" numeric(12, 2) DEFAULT '0.00' NOT NULL,
  "currency" varchar(8) DEFAULT 'INR' NOT NULL,
  "status" varchar(32) DEFAULT 'ACTIVE' NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE UNIQUE INDEX IF NOT EXISTS "wallets_owner_type_idx" ON "wallets" USING btree ("owner_type","owner_id","wallet_type");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "wallet_transactions" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "wallet_id" uuid NOT NULL REFERENCES "wallets"("id") ON DELETE cascade,
  "type" "wallet_transaction_type" NOT NULL,
  "amount" numeric(12, 2) NOT NULL,
  "balance_before" numeric(12, 2) NOT NULL,
  "balance_after" numeric(12, 2) NOT NULL,
  "reference_type" varchar(64),
  "reference_id" uuid,
  "description" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "wallet_transactions_wallet_id_idx" ON "wallet_transactions" USING btree ("wallet_id");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "ledger_entries" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "order_id" uuid,
  "account_type" "ledger_account_type" NOT NULL,
  "account_id" uuid,
  "entry_type" "wallet_transaction_type" NOT NULL,
  "amount" numeric(12, 2) NOT NULL,
  "reference_type" varchar(64),
  "reference_id" uuid,
  "description" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "ledger_entries_reference_idx" ON "ledger_entries" USING btree ("reference_id");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "wallet_top_ups" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "wallet_id" uuid NOT NULL REFERENCES "wallets"("id") ON DELETE cascade,
  "user_id" uuid NOT NULL REFERENCES "users"("id") ON DELETE cascade,
  "amount" numeric(12, 2) NOT NULL,
  "currency" varchar(8) DEFAULT 'INR' NOT NULL,
  "provider_order_id" varchar(128) NOT NULL,
  "status" varchar(32) DEFAULT 'PENDING' NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE UNIQUE INDEX IF NOT EXISTS "wallet_top_ups_provider_order_id_idx" ON "wallet_top_ups" USING btree ("provider_order_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "wallet_top_ups_user_id_idx" ON "wallet_top_ups" USING btree ("user_id");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "subscription_plans" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "name" varchar(128) NOT NULL,
  "description" text,
  "price" numeric(12, 2) NOT NULL,
  "billing_period" "subscription_billing_period" NOT NULL,
  "features" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "provider_plan_id" varchar(128),
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "subscriptions" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL REFERENCES "users"("id") ON DELETE cascade,
  "plan_id" uuid NOT NULL REFERENCES "subscription_plans"("id"),
  "status" "subscription_status" DEFAULT 'PENDING' NOT NULL,
  "starts_at" timestamp with time zone,
  "expires_at" timestamp with time zone,
  "provider" varchar(32) DEFAULT 'RAZORPAY' NOT NULL,
  "provider_subscription_id" varchar(128),
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "subscriptions_user_id_idx" ON "subscriptions" USING btree ("user_id");--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "subscriptions_provider_subscription_id_idx" ON "subscriptions" USING btree ("provider_subscription_id");
