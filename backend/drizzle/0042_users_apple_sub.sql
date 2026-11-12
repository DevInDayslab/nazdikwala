ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "apple_sub" varchar(255);--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "users_apple_sub_uidx" ON "users" ("apple_sub") WHERE "apple_sub" IS NOT NULL;
