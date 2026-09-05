ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "password_hash" varchar(255);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "users_email_unique_idx" ON "users" (lower("email")) WHERE "email" IS NOT NULL;
