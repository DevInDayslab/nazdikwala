DO $$ BEGIN
  CREATE TYPE "subscription_billing_period" AS ENUM('MONTHLY', 'YEARLY');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE TYPE "subscription_status" AS ENUM('ACTIVE', 'CANCELLED', 'EXPIRED', 'PENDING');
EXCEPTION WHEN duplicate_object THEN null;
END $$;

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
);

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
);

CREATE INDEX IF NOT EXISTS "subscriptions_user_id_idx" ON "subscriptions" USING btree ("user_id");
CREATE UNIQUE INDEX IF NOT EXISTS "subscriptions_provider_subscription_id_idx" ON "subscriptions" USING btree ("provider_subscription_id");
