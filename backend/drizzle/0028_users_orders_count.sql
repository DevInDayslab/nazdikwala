ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "orders_count" integer DEFAULT 0 NOT NULL;
--> statement-breakpoint
UPDATE users AS u
SET
  orders_count = sub.orders_count,
  updated_at = now()
FROM (
  SELECT
    user_id,
    count(*)::int AS orders_count
  FROM orders
  GROUP BY user_id
) AS sub
WHERE u.id = sub.user_id;
