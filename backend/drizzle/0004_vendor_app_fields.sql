ALTER TABLE "vendors" ADD COLUMN IF NOT EXISTS "fssai_license_number" varchar(14);--> statement-breakpoint
ALTER TABLE "vendors" ADD COLUMN IF NOT EXISTS "custom_category_label" varchar(255);--> statement-breakpoint
ALTER TABLE "vendors" ADD COLUMN IF NOT EXISTS "supports_advance_booking" boolean DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE "orders" ADD COLUMN IF NOT EXISTS "rider_name" varchar(100);--> statement-breakpoint
ALTER TABLE "orders" ADD COLUMN IF NOT EXISTS "rider_phone" varchar(20);--> statement-breakpoint
ALTER TABLE "coupons" ADD COLUMN IF NOT EXISTS "vendor_id" uuid;--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "coupons" ADD CONSTRAINT "coupons_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "orders_vendor_status_created_idx" ON "orders" USING btree ("vendor_id","order_status","created_at");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "products_vendor_active_idx" ON "products" USING btree ("vendor_id","is_active");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "coupons_vendor_id_idx" ON "coupons" USING btree ("vendor_id");
