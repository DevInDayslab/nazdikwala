CREATE INDEX IF NOT EXISTS "orders_user_created_idx" ON "orders" ("user_id","created_at" DESC);--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "order_items_order_id_idx" ON "order_items" ("order_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "order_status_history_order_id_idx" ON "order_status_history" ("order_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "payments_order_id_idx" ON "payments" ("order_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "user_addresses_user_id_idx" ON "user_addresses" ("user_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "auth_sessions_user_id_idx" ON "auth_sessions" ("user_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "notifications_user_created_idx" ON "notifications" ("user_id","created_at" DESC);--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "services_vendor_id_idx" ON "services" ("vendor_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "products_catalog_section_id_idx" ON "products" ("catalog_section_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "product_highlights_product_id_idx" ON "product_highlights" ("product_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "reviews_vendor_id_idx" ON "reviews" ("vendor_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "vendors_owner_user_id_idx" ON "vendors" ("owner_user_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "jobs_vendor_id_idx" ON "jobs" ("vendor_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "local_events_vendor_id_idx" ON "local_events" ("vendor_id");
