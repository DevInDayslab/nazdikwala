CREATE EXTENSION IF NOT EXISTS pg_trgm;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "products_vendor_id_idx" ON "products" USING btree ("vendor_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "products_name_trgm_idx" ON "products" USING gin ("name" gin_trgm_ops);--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "vendors_name_trgm_idx" ON "vendors" USING gin ("name" gin_trgm_ops);--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "vendors_locality_trgm_idx" ON "vendors" USING gin ("locality" gin_trgm_ops);--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "vendors_city_trgm_idx" ON "vendors" USING gin ("city" gin_trgm_ops);
