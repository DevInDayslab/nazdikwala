DO $$ BEGIN
  CREATE TYPE "listing_status" AS ENUM ('active', 'sold', 'expired', 'under_review', 'removed');
EXCEPTION WHEN duplicate_object THEN null;
END $$;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "classified_listings" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"short_code" varchar(8) NOT NULL DEFAULT gloxal_short_code(),
	"seller_id" uuid NOT NULL REFERENCES "users"("id") ON DELETE cascade,
	"title" varchar(80) NOT NULL,
	"description" text NOT NULL,
	"category" varchar(32) NOT NULL,
	"condition" varchar(16) NOT NULL,
	"price" integer NOT NULL,
	"is_free" boolean DEFAULT false NOT NULL,
	"images" jsonb NOT NULL,
	"locality" varchar(120) NOT NULL,
	"pincode" varchar(10),
	"latitude" double precision NOT NULL,
	"longitude" double precision NOT NULL,
	"status" "listing_status" DEFAULT 'active' NOT NULL,
	"report_count" integer DEFAULT 0 NOT NULL,
	"expires_at" timestamp with time zone NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "classified_listings_short_code_uidx" ON "classified_listings" ("short_code");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classified_listings_seller_idx" ON "classified_listings" ("seller_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classified_listings_feed_idx" ON "classified_listings" ("status", "expires_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "user_blocks" (
	"blocker_id" uuid NOT NULL REFERENCES "users"("id") ON DELETE cascade,
	"blocked_id" uuid NOT NULL REFERENCES "users"("id") ON DELETE cascade,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	PRIMARY KEY ("blocker_id", "blocked_id")
);
--> statement-breakpoint
ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "marketplace_terms_accepted_at" timestamp with time zone;
--> statement-breakpoint
ALTER TABLE "conversations" ADD COLUMN IF NOT EXISTS "type" varchar(8) DEFAULT 'shop' NOT NULL;
--> statement-breakpoint
ALTER TABLE "conversations" ADD COLUMN IF NOT EXISTS "peer_user_id" uuid REFERENCES "users"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "conversations" ADD COLUMN IF NOT EXISTS "active_listing_id" uuid REFERENCES "classified_listings"("id") ON DELETE set null;
--> statement-breakpoint
ALTER TABLE "conversations" ALTER COLUMN "vendor_id" DROP NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "conversations_p2p_pair_uidx" ON "conversations" ("customer_user_id", "peer_user_id") WHERE "peer_user_id" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "messages" ADD COLUMN IF NOT EXISTS "message_type" varchar(16) DEFAULT 'text' NOT NULL;
--> statement-breakpoint
ALTER TABLE "messages" ADD COLUMN IF NOT EXISTS "listing_id" uuid REFERENCES "classified_listings"("id") ON DELETE set null;
--> statement-breakpoint
ALTER TABLE "reports" ADD COLUMN IF NOT EXISTS "listing_id" uuid REFERENCES "classified_listings"("id") ON DELETE set null;
--> statement-breakpoint
ALTER TABLE "reports" ADD COLUMN IF NOT EXISTS "conversation_id" uuid REFERENCES "conversations"("id") ON DELETE set null;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "reports_reporter_listing_uidx" ON "reports" ("reporter_user_id", "listing_id") WHERE "listing_id" IS NOT NULL;
