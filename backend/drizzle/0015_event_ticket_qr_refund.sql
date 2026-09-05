DO $$ BEGIN
  CREATE TYPE "event_ticket_status" AS ENUM('PENDING', 'CONFIRMED', 'CANCELLED', 'USED', 'REFUNDED');
EXCEPTION WHEN duplicate_object THEN null;
END $$;--> statement-breakpoint

ALTER TABLE "event_tickets" ADD COLUMN IF NOT EXISTS "purchase_id" uuid;--> statement-breakpoint

UPDATE "event_tickets" SET "purchase_id" = "id" WHERE "purchase_id" IS NULL;--> statement-breakpoint

ALTER TABLE "event_tickets" ALTER COLUMN "purchase_id" SET NOT NULL;--> statement-breakpoint

CREATE INDEX IF NOT EXISTS "event_tickets_purchase_id_idx" ON "event_tickets" ("purchase_id");--> statement-breakpoint

ALTER TABLE "event_tickets" ALTER COLUMN "status" DROP DEFAULT;--> statement-breakpoint
ALTER TABLE "event_tickets" ALTER COLUMN "status" TYPE "event_ticket_status" USING "status"::"event_ticket_status";--> statement-breakpoint
ALTER TABLE "event_tickets" ALTER COLUMN "status" SET DEFAULT 'PENDING';
