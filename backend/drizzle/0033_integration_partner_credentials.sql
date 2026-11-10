ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "outbound_partner_secret_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "outbound_partner_secret_previous_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "outbound_partner_secret_rotated_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "outbound_partner_secret_revoked_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "inbound_partner_secret_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "inbound_partner_secret_previous_ciphertext" text;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "inbound_partner_secret_rotated_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "inbound_partner_secret_revoked_at" timestamp with time zone;--> statement-breakpoint
UPDATE "vendor_integrations" SET "outbound_partner_secret_ciphertext" = "partner_secret_ciphertext" WHERE "partner_secret_ciphertext" IS NOT NULL AND "outbound_partner_secret_ciphertext" IS NULL;--> statement-breakpoint
UPDATE "vendor_integrations" SET "outbound_partner_secret_previous_ciphertext" = "partner_secret_previous_ciphertext" WHERE "partner_secret_previous_ciphertext" IS NOT NULL AND "outbound_partner_secret_previous_ciphertext" IS NULL;--> statement-breakpoint
UPDATE "vendor_integrations" SET "outbound_partner_secret_rotated_at" = "partner_secret_rotated_at" WHERE "partner_secret_rotated_at" IS NOT NULL AND "outbound_partner_secret_rotated_at" IS NULL;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "vendor_integrations" DROP COLUMN "partner_secret_ciphertext";
EXCEPTION
 WHEN undefined_column THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "vendor_integrations" DROP COLUMN "partner_secret_previous_ciphertext";
EXCEPTION
 WHEN undefined_column THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "vendor_integrations" DROP COLUMN "partner_secret_rotated_at";
EXCEPTION
 WHEN undefined_column THEN null;
END $$;--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_partner_nonces" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"nonce" varchar(128) NOT NULL,
	"expires_at" timestamp with time zone NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "integration_partner_nonces_uidx" ON "integration_partner_nonces" USING btree ("integration_id","nonce");
