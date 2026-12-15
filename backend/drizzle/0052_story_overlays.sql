ALTER TABLE "stories" ADD COLUMN IF NOT EXISTS "overlays" jsonb;
--> statement-breakpoint
ALTER TABLE "stories" ADD COLUMN IF NOT EXISTS "video_duration_ms" integer;
