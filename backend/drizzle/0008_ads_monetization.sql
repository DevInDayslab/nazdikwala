-- Ads monetization: campaigns, ads, events (CPC model)

DROP TABLE IF EXISTS "ad_events";--> statement-breakpoint

ALTER TABLE "ad_campaigns" DROP COLUMN IF EXISTS "campaign_type";--> statement-breakpoint
ALTER TABLE "ad_campaigns" ADD COLUMN IF NOT EXISTS "budget_minor" integer;--> statement-breakpoint
ALTER TABLE "ad_campaigns" ADD COLUMN IF NOT EXISTS "spent_minor" integer DEFAULT 0 NOT NULL;--> statement-breakpoint
ALTER TABLE "ad_campaigns" ADD COLUMN IF NOT EXISTS "bid_amount_minor" integer;--> statement-breakpoint
UPDATE "ad_campaigns" SET "budget_minor" = COALESCE("daily_budget_minor", 0) WHERE "budget_minor" IS NULL;--> statement-breakpoint
UPDATE "ad_campaigns" SET "bid_amount_minor" = 100 WHERE "bid_amount_minor" IS NULL;--> statement-breakpoint
ALTER TABLE "ad_campaigns" ALTER COLUMN "budget_minor" SET NOT NULL;--> statement-breakpoint
ALTER TABLE "ad_campaigns" ALTER COLUMN "bid_amount_minor" SET NOT NULL;--> statement-breakpoint
ALTER TABLE "ad_campaigns" ALTER COLUMN "status" SET DEFAULT 'DRAFT';--> statement-breakpoint

DO $$ BEGIN
  ALTER TYPE "ad_campaign_status" ADD VALUE IF NOT EXISTS 'PENDING';
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TYPE "ad_campaign_status" ADD VALUE IF NOT EXISTS 'COMPLETED';
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
-- ENDED -> COMPLETED is mapped in application code. Postgres cannot use a
-- newly added enum value in the same transaction as ALTER TYPE ADD VALUE.

DO $$ BEGIN
  CREATE TYPE "ad_type" AS ENUM('SPONSORED_VENDOR', 'SPONSORED_PRODUCT');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  CREATE TYPE "ad_status" AS ENUM('ACTIVE', 'PAUSED', 'INACTIVE');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "ads" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "campaign_id" uuid NOT NULL,
  "vendor_id" uuid NOT NULL,
  "product_id" uuid,
  "ad_type" "ad_type" NOT NULL,
  "title" varchar(255) NOT NULL,
  "image_url" text,
  "status" "ad_status" DEFAULT 'ACTIVE' NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "ad_events" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "ad_id" uuid NOT NULL,
  "vendor_id" uuid NOT NULL,
  "user_id" uuid,
  "event_type" "ad_event_type" NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "ad_campaigns_status_idx" ON "ad_campaigns" USING btree ("status");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ad_campaigns_starts_at_idx" ON "ad_campaigns" USING btree ("starts_at");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ads_campaign_id_idx" ON "ads" USING btree ("campaign_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ads_vendor_id_idx" ON "ads" USING btree ("vendor_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ads_product_id_idx" ON "ads" USING btree ("product_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ads_status_idx" ON "ads" USING btree ("status");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ad_events_ad_id_idx" ON "ad_events" USING btree ("ad_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ad_events_user_id_idx" ON "ad_events" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ad_events_created_at_idx" ON "ad_events" USING btree ("created_at");--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "ads" ADD CONSTRAINT "ads_campaign_id_ad_campaigns_id_fk" FOREIGN KEY ("campaign_id") REFERENCES "public"."ad_campaigns"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TABLE "ads" ADD CONSTRAINT "ads_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TABLE "ads" ADD CONSTRAINT "ads_product_id_products_id_fk" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TABLE "ad_events" ADD CONSTRAINT "ad_events_ad_id_ads_id_fk" FOREIGN KEY ("ad_id") REFERENCES "public"."ads"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TABLE "ad_events" ADD CONSTRAINT "ad_events_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TABLE "ad_events" ADD CONSTRAINT "ad_events_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN null;
END $$;
