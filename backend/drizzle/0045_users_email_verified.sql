ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "email_verified" boolean NOT NULL DEFAULT false;--> statement-breakpoint
-- Accounts that provably used Google or Apple: no phone (only those sign-ups
-- create one), an Apple id, or a Google photo (uploads cannot fake that URL).
UPDATE "users" SET "email_verified" = true WHERE "email" IS NOT NULL AND ("phone" IS NULL OR "apple_sub" IS NOT NULL OR "profile_image_url" LIKE 'https://%.googleusercontent.com/%');
