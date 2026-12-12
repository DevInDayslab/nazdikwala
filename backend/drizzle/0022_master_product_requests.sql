DO $$ BEGIN
 CREATE TYPE "public"."master_product_request_status" AS ENUM('PENDING', 'APPROVED', 'REJECTED');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "master_product_requests" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"requested_by_user_id" uuid NOT NULL,
	"vendor_id" uuid,
	"name" varchar(255) NOT NULL,
	"description" text NOT NULL,
	"mrp" numeric(12, 2) NOT NULL,
	"image_url" text,
	"category_slug" varchar(128),
	"status" "master_product_request_status" DEFAULT 'PENDING' NOT NULL,
	"admin_notes" text,
	"master_product_id" uuid,
	"reviewed_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "master_product_requests" ADD CONSTRAINT "master_product_requests_requested_by_user_id_users_id_fk" FOREIGN KEY ("requested_by_user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "master_product_requests" ADD CONSTRAINT "master_product_requests_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "master_product_requests" ADD CONSTRAINT "master_product_requests_master_product_id_master_products_id_fk" FOREIGN KEY ("master_product_id") REFERENCES "public"."master_products"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "master_product_requests_status_idx" ON "master_product_requests" ("status");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "master_product_requests_user_idx" ON "master_product_requests" ("requested_by_user_id");
