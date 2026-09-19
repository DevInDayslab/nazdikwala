UPDATE vendors AS v
SET
  rating_count = sub.rating_count,
  rating_average = sub.rating_average,
  updated_at = now()
FROM (
  SELECT
    vendor_id,
    count(*)::int AS rating_count,
    round(avg(rating)::numeric, 2) AS rating_average
  FROM reviews
  GROUP BY vendor_id
) AS sub
WHERE v.id = sub.vendor_id;
