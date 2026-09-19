DO $$ BEGIN
  ALTER TYPE "ad_campaign_status" ADD VALUE IF NOT EXISTS 'REJECTED';
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TYPE "ad_type" ADD VALUE IF NOT EXISTS 'CATEGORY_BOOST';
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TYPE "ad_type" ADD VALUE IF NOT EXISTS 'JOB_BOOST';
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

ALTER TABLE "ads" ADD COLUMN IF NOT EXISTS "category_id" uuid;--> statement-breakpoint
ALTER TABLE "ads" ADD COLUMN IF NOT EXISTS "job_id" uuid;--> statement-breakpoint
ALTER TABLE "ad_events" ADD COLUMN IF NOT EXISTS "placement" varchar(32);--> statement-breakpoint
ALTER TABLE "ad_events" ADD COLUMN IF NOT EXISTS "clearing_price_minor" integer;--> statement-breakpoint

DO $$ BEGIN
  ALTER TABLE "ads" ADD CONSTRAINT "ads_category_id_categories_id_fk"
    FOREIGN KEY ("category_id") REFERENCES "categories"("id") ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint
DO $$ BEGIN
  ALTER TABLE "ads" ADD CONSTRAINT "ads_job_id_jobs_id_fk"
    FOREIGN KEY ("job_id") REFERENCES "jobs"("id") ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "ads_category_id_idx" ON "ads" USING btree ("category_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ads_job_id_idx" ON "ads" USING btree ("job_id");
