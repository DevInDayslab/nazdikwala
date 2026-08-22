CREATE TYPE "public"."vendor_kind" AS ENUM('SHOP', 'SERVICE_PROVIDER');--> statement-breakpoint
ALTER TABLE "categories" ADD COLUMN "vendor_kind" "vendor_kind" DEFAULT 'SHOP' NOT NULL;--> statement-breakpoint
ALTER TABLE "vendors" ADD COLUMN "vendor_kind" "vendor_kind" DEFAULT 'SHOP' NOT NULL;--> statement-breakpoint
CREATE TABLE "vendor_operating_hours" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"vendor_id" uuid NOT NULL,
	"day_of_week" smallint NOT NULL,
	"opens_at" varchar(5) NOT NULL,
	"closes_at" varchar(5) NOT NULL,
	"is_closed" boolean DEFAULT false NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint
ALTER TABLE "vendor_operating_hours" ADD CONSTRAINT "vendor_operating_hours_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "vendor_operating_hours_vendor_day_unique" ON "vendor_operating_hours" USING btree ("vendor_id","day_of_week");--> statement-breakpoint
CREATE INDEX "vendor_operating_hours_vendor_id_idx" ON "vendor_operating_hours" USING btree ("vendor_id");--> statement-breakpoint
CREATE INDEX "vendors_category_id_idx" ON "vendors" USING btree ("category_id");--> statement-breakpoint
CREATE INDEX "vendors_verification_status_idx" ON "vendors" USING btree ("verification_status");--> statement-breakpoint
CREATE INDEX "vendors_vendor_kind_idx" ON "vendors" USING btree ("vendor_kind");--> statement-breakpoint
CREATE INDEX "vendors_lat_lng_idx" ON "vendors" USING btree ("latitude","longitude");--> statement-breakpoint
CREATE INDEX "vendors_is_late_night_idx" ON "vendors" USING btree ("is_late_night");--> statement-breakpoint
CREATE INDEX "vendors_rating_average_idx" ON "vendors" USING btree ("rating_average");
