CREATE TABLE IF NOT EXISTS "stories" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"vendor_id" uuid NOT NULL REFERENCES "vendors"("id") ON DELETE cascade,
	"type" varchar(8) NOT NULL,
	"text" text,
	"bg_color" varchar(7),
	"image_url" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"expires_at" timestamp with time zone NOT NULL
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "stories_vendor_expires_idx" ON "stories" ("vendor_id","expires_at");
