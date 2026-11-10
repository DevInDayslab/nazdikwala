ALTER TABLE "products" ADD COLUMN IF NOT EXISTS "requires_preparation" boolean DEFAULT true NOT NULL;

UPDATE "products" AS p
SET "requires_preparation" = CASE
  WHEN c.slug IN ('restaurant-food', 'cafe-beverages', 'bakery-sweets') THEN true
  WHEN c.slug IS NOT NULL THEN false
  ELSE true
END
FROM "vendors" AS v
LEFT JOIN "categories" AS c ON v.category_id = c.id
WHERE p.vendor_id = v.id;

ALTER TABLE "order_items" ADD COLUMN IF NOT EXISTS "requires_preparation" boolean DEFAULT true NOT NULL;

CREATE TABLE IF NOT EXISTS "vendor_delivery_contacts" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"vendor_id" uuid NOT NULL,
	"name" varchar(100) NOT NULL,
	"phone" varchar(20) NOT NULL,
	"created_at" timestamptz DEFAULT now() NOT NULL,
	"updated_at" timestamptz DEFAULT now() NOT NULL
);
--> statement-breakpoint
DO $$ BEGIN
 ALTER TABLE "vendor_delivery_contacts" ADD CONSTRAINT "vendor_delivery_contacts_vendor_id_vendors_id_fk" FOREIGN KEY ("vendor_id") REFERENCES "public"."vendors"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION
 WHEN duplicate_object THEN null;
END $$;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "vendor_delivery_contacts_vendor_phone_uidx" ON "vendor_delivery_contacts" USING btree ("vendor_id","phone");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "vendor_delivery_contacts_vendor_id_idx" ON "vendor_delivery_contacts" USING btree ("vendor_id");
