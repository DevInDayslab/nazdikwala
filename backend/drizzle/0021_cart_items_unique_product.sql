DELETE FROM "cart_items" AS a
USING "cart_items" AS b
WHERE a."cart_id" = b."cart_id"
  AND a."product_id" = b."product_id"
  AND (
    a."updated_at" < b."updated_at"
    OR (a."updated_at" = b."updated_at" AND a."id" < b."id")
  );
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "cart_items_cart_product_uidx"
  ON "cart_items" ("cart_id", "product_id");
