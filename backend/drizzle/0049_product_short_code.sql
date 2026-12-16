-- 8-character Crockford Base32 code for share links (gloxal.com/p/A7K9M2X4).
-- The column default also fills every existing product when it is added.
CREATE OR REPLACE FUNCTION gloxal_short_code() RETURNS varchar
LANGUAGE sql VOLATILE AS $$
  SELECT string_agg(
    substr('0123456789ABCDEFGHJKMNPQRSTVWXYZ', (get_byte(r.b, i) & 31) + 1, 1), ''
  )::varchar
  FROM (SELECT uuid_send(gen_random_uuid()) AS b) AS r,
       unnest(ARRAY[0, 1, 2, 3, 4, 5, 14, 15]) AS i
$$;
--> statement-breakpoint
ALTER TABLE "products" ADD COLUMN "short_code" varchar(8) NOT NULL DEFAULT gloxal_short_code();
--> statement-breakpoint
CREATE UNIQUE INDEX "products_short_code_unique" ON "products" ("short_code");
