ALTER TYPE "service_booking_status" ADD VALUE IF NOT EXISTS 'SCHEDULED';--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "delivery_partner_verification_status" AS ENUM('PENDING', 'VERIFIED', 'REJECTED', 'SUSPENDED');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "delivery_partner_availability_status" AS ENUM('ONLINE', 'OFFLINE', 'SUSPENDED');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "delivery_status" AS ENUM('PENDING_ASSIGNMENT', 'ASSIGNED', 'ACCEPTED', 'REJECTED', 'PICKED_UP', 'OUT_FOR_DELIVERY', 'DELIVERED', 'FAILED', 'CANCELLED');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "delivery_type" AS ENUM('PLATFORM', 'VENDOR');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  CREATE TYPE "order_dispute_status" AS ENUM('OPEN', 'RESOLVED', 'CANCELLED');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

ALTER TABLE "products" ADD COLUMN IF NOT EXISTS "master_product_id" uuid;--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "delivery_partners" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "verification_status" "delivery_partner_verification_status" DEFAULT 'PENDING' NOT NULL,
  "availability_status" "delivery_partner_availability_status" DEFAULT 'OFFLINE' NOT NULL,
  "phone" varchar(20) NOT NULL,
  "name" varchar(255),
  "vehicle_type" varchar(64),
  "cash_in_hand" numeric(12, 2) DEFAULT '0.00' NOT NULL,
  "cash_limit" numeric(12, 2) DEFAULT '10000.00' NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE UNIQUE INDEX IF NOT EXISTS "delivery_partners_user_id_uidx" ON "delivery_partners" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "delivery_partners_availability_idx" ON "delivery_partners" USING btree ("availability_status");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "deliveries" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "order_id" uuid NOT NULL,
  "delivery_partner_id" uuid,
  "delivery_type" "delivery_type" DEFAULT 'PLATFORM' NOT NULL,
  "pickup_address" jsonb,
  "dropoff_address" jsonb,
  "status" "delivery_status" DEFAULT 'PENDING_ASSIGNMENT' NOT NULL,
  "failure_reason" text,
  "assigned_at" timestamp with time zone,
  "accepted_at" timestamp with time zone,
  "picked_up_at" timestamp with time zone,
  "delivered_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "deliveries_order_id_idx" ON "deliveries" USING btree ("order_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "deliveries_partner_id_idx" ON "deliveries" USING btree ("delivery_partner_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "deliveries_status_idx" ON "deliveries" USING btree ("status");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "delivery_status_history" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "delivery_id" uuid NOT NULL,
  "from_status" "delivery_status",
  "to_status" "delivery_status" NOT NULL,
  "changed_by_user_id" uuid,
  "metadata" jsonb,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "delivery_status_history_delivery_id_idx" ON "delivery_status_history" USING btree ("delivery_id");--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "order_disputes" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "order_id" uuid NOT NULL,
  "opened_by_user_id" uuid NOT NULL,
  "reason" text NOT NULL,
  "status" "order_dispute_status" DEFAULT 'OPEN' NOT NULL,
  "resolution_notes" text,
  "resolved_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "order_disputes_order_id_idx" ON "order_disputes" USING btree ("order_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "order_disputes_status_idx" ON "order_disputes" USING btree ("status");--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "delivery_partners" ADD CONSTRAINT "delivery_partners_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "deliveries" ADD CONSTRAINT "deliveries_order_id_orders_id_fk" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "deliveries" ADD CONSTRAINT "deliveries_delivery_partner_id_delivery_partners_id_fk" FOREIGN KEY ("delivery_partner_id") REFERENCES "public"."delivery_partners"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "delivery_status_history" ADD CONSTRAINT "delivery_status_history_delivery_id_deliveries_id_fk" FOREIGN KEY ("delivery_id") REFERENCES "public"."deliveries"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "order_disputes" ADD CONSTRAINT "order_disputes_order_id_orders_id_fk" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "order_disputes" ADD CONSTRAINT "order_disputes_opened_by_user_id_users_id_fk" FOREIGN KEY ("opened_by_user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "products" ADD CONSTRAINT "products_master_product_id_master_products_id_fk" FOREIGN KEY ("master_product_id") REFERENCES "public"."master_products"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "products_master_product_id_idx" ON "products" USING btree ("master_product_id");
