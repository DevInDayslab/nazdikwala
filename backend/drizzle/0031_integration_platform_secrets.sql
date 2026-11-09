CREATE TABLE IF NOT EXISTS "integration_platform_secrets" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"counterpart" text NOT NULL,
	"direction" text NOT NULL,
	"secret_ciphertext" text NOT NULL,
	"key_version" integer DEFAULT 1 NOT NULL,
	"status" text DEFAULT 'active' NOT NULL,
	"grace_expires_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"revoked_at" timestamp with time zone
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "idx_nw_integration_platform_secrets_lookup" ON "integration_platform_secrets" USING btree ("counterpart","direction","status");
