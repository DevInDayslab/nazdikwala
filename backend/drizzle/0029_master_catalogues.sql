DO $$ BEGIN
 CREATE TYPE "public"."master_product_kind" AS ENUM('product', 'dish', 'service');
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
ALTER TABLE "master_products" ADD COLUMN IF NOT EXISTS "sku" varchar(128);--> statement-breakpoint
ALTER TABLE "master_products" ADD COLUMN IF NOT EXISTS "section" varchar(128);--> statement-breakpoint
ALTER TABLE "master_products" ADD COLUMN IF NOT EXISTS "quantity_label" varchar(64);--> statement-breakpoint
ALTER TABLE "master_products" ADD COLUMN IF NOT EXISTS "kind" "master_product_kind" DEFAULT 'product' NOT NULL;--> statement-breakpoint
ALTER TABLE "master_products" ADD COLUMN IF NOT EXISTS "is_veg" boolean;--> statement-breakpoint
ALTER TABLE "products" ADD COLUMN IF NOT EXISTS "needs_review" boolean DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE "services" ADD COLUMN IF NOT EXISTS "needs_review" boolean DEFAULT false NOT NULL;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "master_products_category_slug_idx" ON "master_products" ("category_slug");--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "master_products_sku_uidx" ON "master_products" ("sku");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "products_needs_review_idx" ON "products" ("needs_review");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "services_needs_review_idx" ON "services" ("needs_review");
