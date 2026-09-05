DO $$ BEGIN
  CREATE TYPE "wallet_owner_type" AS ENUM('USER', 'VENDOR', 'DELIVERY_PARTNER');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE TYPE "wallet_transaction_type" AS ENUM('CREDIT', 'DEBIT', 'ADJUSTMENT', 'REFUND', 'SETTLEMENT');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE TYPE "ledger_account_type" AS ENUM('PLATFORM', 'VENDOR', 'DELIVERY_PARTNER', 'CUSTOMER');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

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
);

CREATE UNIQUE INDEX IF NOT EXISTS "wallets_owner_type_idx" ON "wallets" USING btree ("owner_type","owner_id","wallet_type");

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
);

CREATE INDEX IF NOT EXISTS "wallet_transactions_wallet_id_idx" ON "wallet_transactions" USING btree ("wallet_id");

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
);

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
);

CREATE UNIQUE INDEX IF NOT EXISTS "wallet_top_ups_provider_order_id_idx" ON "wallet_top_ups" USING btree ("provider_order_id");
