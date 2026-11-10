DO $$ BEGIN
 CREATE TYPE "public"."integration_credential_status" AS ENUM('active', 'rotating', 'revoked');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 CREATE TYPE "public"."integration_audit_actor" AS ENUM('user_jwt', 'platform_hmac', 'partner_hmac', 'system');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "integration_id" uuid;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "billing_baba_business_id" uuid;--> statement-breakpoint
ALTER TABLE "vendor_integrations" ADD COLUMN IF NOT EXISTS "settings" jsonb DEFAULT '{"default_marketplace_pricing_source":"BILLING_BABA"}'::jsonb NOT NULL;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "vendor_integrations_integration_id_unique" ON "vendor_integrations" USING btree ("integration_id");--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_partner_credentials" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"secret_ciphertext" text NOT NULL,
	"key_version" integer DEFAULT 1 NOT NULL,
	"status" "integration_credential_status" DEFAULT 'active' NOT NULL,
	"grace_expires_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"revoked_at" timestamp with time zone
);--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_partner_credentials" ADD CONSTRAINT "integration_partner_credentials_integration_id_vendor_integrations_integration_id_fk" FOREIGN KEY ("integration_id") REFERENCES "public"."vendor_integrations"("integration_id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "idx_integration_partner_creds_integration" ON "integration_partner_credentials" USING btree ("integration_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "idx_integration_partner_creds_status" ON "integration_partner_credentials" USING btree ("integration_id","status");--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_request_nonces" (
	"integration_id" uuid NOT NULL,
	"nonce" uuid NOT NULL,
	"seen_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_request_nonces" ADD CONSTRAINT "integration_request_nonces_integration_id_vendor_integrations_integration_id_fk" FOREIGN KEY ("integration_id") REFERENCES "public"."vendor_integrations"("integration_id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "uq_integration_request_nonces" ON "integration_request_nonces" USING btree ("integration_id","nonce");--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_idempotency_keys" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"scope" text NOT NULL,
	"vendor_id" uuid,
	"integration_id" uuid,
	"idempotency_key" text NOT NULL,
	"request_hash" text NOT NULL,
	"response_json" jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_idempotency_keys" ADD CONSTRAINT "integration_idempotency_keys_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_idempotency_keys" ADD CONSTRAINT "integration_idempotency_keys_integration_id_vendor_integrations_integration_id_fk" FOREIGN KEY ("integration_id") REFERENCES "public"."vendor_integrations"("integration_id") ON DELETE set null ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "uq_integration_idempotency_scope_key" ON "integration_idempotency_keys" USING btree ("scope","idempotency_key");--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_audit_events" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid,
	"vendor_id" uuid NOT NULL,
	"event_type" text NOT NULL,
	"actor" "integration_audit_actor" NOT NULL,
	"account_id" uuid,
	"correlation_id" text,
	"metadata" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_audit_events" ADD CONSTRAINT "integration_audit_events_integration_id_vendor_integrations_integration_id_fk" FOREIGN KEY ("integration_id") REFERENCES "public"."vendor_integrations"("integration_id") ON DELETE set null ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_audit_events" ADD CONSTRAINT "integration_audit_events_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "idx_integration_audit_integration" ON "integration_audit_events" USING btree ("integration_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "idx_integration_audit_vendor" ON "integration_audit_events" USING btree ("vendor_id");
