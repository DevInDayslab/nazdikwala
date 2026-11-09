CREATE TYPE "public"."integration_link_health" AS ENUM('ok', 'degraded', 'error');--> statement-breakpoint
ALTER TABLE "vendor_integrations" RENAME COLUMN "config" TO "settings";--> statement-breakpoint
ALTER TABLE "vendor_integrations" ALTER COLUMN "settings" SET DEFAULT '{}'::jsonb;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ALTER COLUMN "settings" SET NOT NULL;--> statement-breakpoint
UPDATE "vendor_integrations" SET "settings" = '{}'::jsonb WHERE "settings" IS NULL;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "integration_id" uuid;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "billing_baba_business_id" uuid;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "partner_secret_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "partner_secret_previous_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "partner_secret_rotated_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "link_health" "integration_link_health" DEFAULT 'ok';--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "last_event_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "linked_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN "last_bb_contact_at" timestamp with time zone;--> statement-breakpoint
CREATE UNIQUE INDEX "vendor_integrations_integration_id_uidx" ON "vendor_integrations" USING btree ("integration_id") WHERE "integration_id" is not null;--> statement-breakpoint
CREATE UNIQUE INDEX "vendor_integrations_bb_business_connected_uidx" ON "vendor_integrations" USING btree ("billing_baba_business_id") WHERE "status" = 'CONNECTED' AND "billing_baba_business_id" IS NOT NULL;
