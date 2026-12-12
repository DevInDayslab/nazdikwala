DO $$ BEGIN
 CREATE TYPE "public"."integration_entity_type" AS ENUM('PRODUCT_ITEM', 'ORDER', 'INVOICE_REF', 'MEDIA_ASSET', 'PARTY_CUSTOMER');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 CREATE TYPE "public"."integration_mapping_status" AS ENUM('PENDING', 'ACTIVE', 'UNMAPPED', 'CONFLICT', 'DISABLED', 'ARCHIVED');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 CREATE TYPE "public"."integration_match_method" AS ENUM('BARCODE_EXACT', 'SKU_EXACT', 'PHONE_E164_EXACT', 'MANUAL', 'RECONCILE_CREATE_PEER', 'REJECTED_AMBIGUOUS');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 CREATE TYPE "public"."integration_sync_run_type" AS ENUM('INITIAL_RECONCILE', 'RECONNECT', 'PRICE_POLICY_RECONCILE');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 CREATE TYPE "public"."integration_sync_run_status" AS ENUM('RUNNING', 'COMPLETED', 'FAILED');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 CREATE TYPE "public"."integration_reconcile_phase" AS ENUM('MATCH', 'MEDIA', 'PARTY');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_entity_mappings" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"vendor_integration_id" uuid NOT NULL,
	"entity_type" "integration_entity_type" NOT NULL,
	"nazdikwala_product_id" uuid,
	"billing_baba_item_id" uuid,
	"mapping_status" "integration_mapping_status" NOT NULL,
	"match_method" "integration_match_method",
	"metadata" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"matched_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_sync_runs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"vendor_integration_id" uuid NOT NULL,
	"run_type" "integration_sync_run_type" NOT NULL,
	"status" "integration_sync_run_status" NOT NULL,
	"entity_type" "integration_entity_type" NOT NULL,
	"phase" "integration_reconcile_phase" NOT NULL,
	"counters" jsonb DEFAULT '{"linked":0,"created":0,"conflicts":0,"failed":0}'::jsonb NOT NULL,
	"percent_complete" smallint DEFAULT 0 NOT NULL,
	"error_message" text,
	"started_at" timestamp with time zone DEFAULT now() NOT NULL,
	"completed_at" timestamp with time zone,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_reconciliation_checkpoints" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"sync_run_id" uuid NOT NULL,
	"entity_type" "integration_entity_type" NOT NULL,
	"phase" "integration_reconcile_phase" NOT NULL,
	"nw_product_cursor" text,
	"bb_catalog_cursor" text,
	"bb_items_indexed" boolean DEFAULT false NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_entity_mappings" ADD CONSTRAINT "integration_entity_mappings_vendor_integration_id_vendor_integrations_id_fk" FOREIGN KEY ("vendor_integration_id") REFERENCES "public"."vendor_integrations"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_entity_mappings" ADD CONSTRAINT "integration_entity_mappings_nazdikwala_product_id_products_id_fk" FOREIGN KEY ("nazdikwala_product_id") REFERENCES "public"."products"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_sync_runs" ADD CONSTRAINT "integration_sync_runs_vendor_integration_id_vendor_integrations_id_fk" FOREIGN KEY ("vendor_integration_id") REFERENCES "public"."vendor_integrations"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "integration_reconciliation_checkpoints" ADD CONSTRAINT "integration_reconciliation_checkpoints_sync_run_id_integration_sync_runs_id_fk" FOREIGN KEY ("sync_run_id") REFERENCES "public"."integration_sync_runs"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "integration_entity_mappings_nw_product_uidx" ON "integration_entity_mappings" USING btree ("integration_id","entity_type","nazdikwala_product_id") WHERE "integration_entity_mappings"."entity_type" = 'PRODUCT_ITEM' AND "nazdikwala_product_id" is not null;--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "integration_entity_mappings_bb_item_active_uidx" ON "integration_entity_mappings" USING btree ("integration_id","entity_type","billing_baba_item_id") WHERE "integration_entity_mappings"."entity_type" = 'PRODUCT_ITEM' AND "billing_baba_item_id" is not null AND "mapping_status" = 'ACTIVE';--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_entity_mappings_status_idx" ON "integration_entity_mappings" USING btree ("integration_id","entity_type","mapping_status");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_entity_mappings_integration_idx" ON "integration_entity_mappings" USING btree ("integration_id");--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "integration_sync_runs_running_uidx" ON "integration_sync_runs" USING btree ("integration_id") WHERE "integration_sync_runs"."status" = 'RUNNING';--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_sync_runs_integration_idx" ON "integration_sync_runs" USING btree ("integration_id","run_type","status");--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "integration_reconciliation_checkpoints_run_uidx" ON "integration_reconciliation_checkpoints" USING btree ("sync_run_id","entity_type","phase");
