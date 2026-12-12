-- 0045 trusted every account with an Apple id, but the old Apple sign-in stored
-- whatever email the app sent. Clear the flag on accounts from before the fix.
UPDATE "users" SET "email_verified" = false WHERE "apple_sub" IS NOT NULL AND "created_at" < '2026-12-13T04:15:00+05:30';
