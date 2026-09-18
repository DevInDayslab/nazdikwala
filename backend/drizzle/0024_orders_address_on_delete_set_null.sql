ALTER TABLE "orders" DROP CONSTRAINT "orders_customer_address_id_user_addresses_id_fk";
--> statement-breakpoint
ALTER TABLE "orders" ADD CONSTRAINT "orders_customer_address_id_user_addresses_id_fk" FOREIGN KEY ("customer_address_id") REFERENCES "public"."user_addresses"("id") ON DELETE set null ON UPDATE no action;
