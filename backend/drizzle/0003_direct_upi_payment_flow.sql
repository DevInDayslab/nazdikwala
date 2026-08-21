ALTER TYPE "public"."order_payment_status" ADD VALUE IF NOT EXISTS 'CUSTOMER_MARKED_PAID';--> statement-breakpoint
ALTER TYPE "public"."order_payment_status" ADD VALUE IF NOT EXISTS 'VENDOR_PAYMENT_CONFIRMED';--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "media_assets" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"storage_key" text NOT NULL,
	"url" text,
	"mime_type" varchar(128) NOT NULL,
	"file_size" integer,
	"width" integer,
	"height" integer,
	"owner_type" varchar(64) NOT NULL,
	"owner_id" uuid NOT NULL,
	"purpose" varchar(64) NOT NULL DEFAULT 'generic',
	"status" varchar(32) NOT NULL DEFAULT 'PENDING_UPLOAD',
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
ALTER TABLE "payments" ADD COLUMN IF NOT EXISTS "screenshot_asset_id" uuid;--> statement-breakpoint
ALTER TABLE "orders" ADD COLUMN IF NOT EXISTS "customer_marked_paid_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "orders" ADD COLUMN IF NOT EXISTS "dispute_deadline_at" timestamp with time zone;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "payments" ADD CONSTRAINT "payments_screenshot_asset_id_media_assets_id_fk" FOREIGN KEY ("screenshot_asset_id") REFERENCES "public"."media_assets"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;
