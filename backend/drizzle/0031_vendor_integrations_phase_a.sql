DO $$ BEGIN
 CREATE TYPE "public"."integration_link_health" AS ENUM('ok', 'degraded', 'error');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "vendor_integrations" RENAME COLUMN "config" TO "settings";
EXCEPTION
 WHEN undefined_column THEN null;
 WHEN duplicate_column THEN null;
END $$;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ALTER COLUMN "settings" SET DEFAULT '{}'::jsonb;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ALTER COLUMN "settings" SET NOT NULL;--> statement-breakpoint
UPDATE "vendor_integrations" SET "settings" = '{}'::jsonb WHERE "settings" IS NULL;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "integration_id" uuid;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "billing_baba_business_id" uuid;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "partner_secret_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "partner_secret_previous_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "partner_secret_rotated_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "link_health" "integration_link_health" DEFAULT 'ok';--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "last_event_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "linked_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "last_bb_contact_at" timestamp with time zone;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "vendor_integrations_integration_id_uidx" ON "vendor_integrations" USING btree ("integration_id") WHERE "integration_id" is not null;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "vendor_integrations_bb_business_connected_uidx" ON "vendor_integrations" USING btree ("billing_baba_business_id") WHERE "status" = 'CONNECTED' AND "billing_baba_business_id" IS NOT NULL;
