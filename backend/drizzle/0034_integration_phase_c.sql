CREATE TYPE "public"."integration_event_apply_status" AS ENUM('RECEIVED', 'APPLIED', 'SKIPPED_ECHO', 'STALE_REVISION', 'FAILED');--> statement-breakpoint
CREATE TYPE "public"."integration_outbound_kind" AS ENUM('MOVEMENT_INTENT', 'ORDER_WEBHOOK');--> statement-breakpoint
CREATE TYPE "public"."integration_outbound_status" AS ENUM('PENDING', 'SENT', 'FAILED');--> statement-breakpoint
CREATE TYPE "public"."integration_reservation_status" AS ENUM('ACTIVE', 'RELEASED', 'CONSUMED', 'EXPIRED');--> statement-breakpoint
CREATE TABLE "integration_events" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"event_id" uuid NOT NULL,
	"event_type" varchar(128) NOT NULL,
	"direction" varchar(16) DEFAULT 'INBOUND' NOT NULL,
	"echo_suppress_key" varchar(128),
	"origin_system" varchar(32),
	"origin_revision" text,
	"entity_mapping_id" uuid,
	"apply_status" "integration_event_apply_status" DEFAULT 'RECEIVED' NOT NULL,
	"payload" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"error_code" varchar(64),
	"retryable" boolean,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"processed_at" timestamp with time zone
);
--> statement-breakpoint
CREATE TABLE "integration_outbound_deliveries" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"vendor_integration_id" uuid NOT NULL,
	"kind" "integration_outbound_kind" NOT NULL,
	"idempotency_key" varchar(128) NOT NULL,
	"movement_intent_id" uuid,
	"payload" jsonb NOT NULL,
	"status" "integration_outbound_status" DEFAULT 'PENDING' NOT NULL,
	"attempts" smallint DEFAULT 0 NOT NULL,
	"next_retry_at" timestamp with time zone DEFAULT now() NOT NULL,
	"last_error_code" varchar(64),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "integration_marketplace_reservations" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"integration_id" uuid NOT NULL,
	"vendor_id" uuid NOT NULL,
	"product_id" uuid NOT NULL,
	"quantity" numeric(18, 4) NOT NULL,
	"order_id" uuid,
	"status" "integration_reservation_status" DEFAULT 'ACTIVE' NOT NULL,
	"expires_at" timestamp with time zone NOT NULL,
	"idempotency_key" varchar(128) NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "inventory" ADD COLUMN "available_to_sell_quantity" numeric(18, 4);--> statement-breakpoint
ALTER TABLE "inventory" ADD COLUMN "bb_base_unit" varchar(64);--> statement-breakpoint
ALTER TABLE "inventory" ADD COLUMN "availability_computed_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "inventory" ADD COLUMN "availability_stale_after" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "integration_reconciliation_checkpoints" ADD COLUMN "entity_mapping_cursor" text;--> statement-breakpoint
ALTER TABLE "integration_outbound_deliveries" ADD CONSTRAINT "integration_outbound_deliveries_vendor_integration_id_vendor_integrations_id_fk" FOREIGN KEY ("vendor_integration_id") REFERENCES "public"."vendor_integrations"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "integration_marketplace_reservations" ADD CONSTRAINT "integration_marketplace_reservations_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "integration_marketplace_reservations" ADD CONSTRAINT "integration_marketplace_reservations_product_id_products_id_fk" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "integration_events_dedup_uidx" ON "integration_events" USING btree ("integration_id","event_id");--> statement-breakpoint
CREATE INDEX "integration_events_echo_uidx" ON "integration_events" USING btree ("integration_id","echo_suppress_key") WHERE "echo_suppress_key" is not null;--> statement-breakpoint
CREATE UNIQUE INDEX "integration_outbound_idempotency_uidx" ON "integration_outbound_deliveries" USING btree ("integration_id","kind","idempotency_key");--> statement-breakpoint
CREATE UNIQUE INDEX "integration_outbound_movement_uidx" ON "integration_outbound_deliveries" USING btree ("integration_id","movement_intent_id") WHERE "movement_intent_id" is not null;--> statement-breakpoint
CREATE INDEX "integration_outbound_pending_idx" ON "integration_outbound_deliveries" USING btree ("status","next_retry_at") WHERE "status" = 'PENDING';--> statement-breakpoint
CREATE UNIQUE INDEX "integration_reservations_idempotency_uidx" ON "integration_marketplace_reservations" USING btree ("integration_id","idempotency_key");--> statement-breakpoint
CREATE INDEX "integration_reservations_product_active_idx" ON "integration_marketplace_reservations" USING btree ("integration_id","product_id","status") WHERE "status" = 'ACTIVE';
