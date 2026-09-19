UPDATE vendors AS v
SET
  completed_orders_count = sub.completed_orders_count,
  updated_at = now()
FROM (
  SELECT
    vendor_id,
    count(*)::int AS completed_orders_count
  FROM orders
  WHERE order_status = 'COMPLETED'
  GROUP BY vendor_id
) AS sub
WHERE v.id = sub.vendor_id
  AND v.completed_orders_count < sub.completed_orders_count;
