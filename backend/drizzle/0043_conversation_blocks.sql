ALTER TABLE "conversations" ADD COLUMN IF NOT EXISTS "blocked_by_customer_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "conversations" ADD COLUMN IF NOT EXISTS "blocked_by_vendor_at" timestamp with time zone;
