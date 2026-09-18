UPDATE "carts" AS a
SET "status" = 'ABANDONED', "updated_at" = now()
FROM "carts" AS b
WHERE a."user_id" = b."user_id"
  AND a."vendor_id" = b."vendor_id"
  AND a."status" = 'ACTIVE'
  AND b."status" = 'ACTIVE'
  AND (
    a."updated_at" < b."updated_at"
    OR (a."updated_at" = b."updated_at" AND a."id" < b."id")
  );
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "carts_user_vendor_active_uidx"
  ON "carts" ("user_id", "vendor_id")
  WHERE "status" = 'ACTIVE';
