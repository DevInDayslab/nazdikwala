ALTER TABLE "local_events" ADD COLUMN IF NOT EXISTS "ticket_price_minor" integer DEFAULT 10000 NOT NULL;--> statement-breakpoint

CREATE TABLE IF NOT EXISTS "event_tickets" (
  "id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
  "event_id" uuid NOT NULL REFERENCES "local_events"("id") ON DELETE CASCADE,
  "quantity" integer DEFAULT 1 NOT NULL,
  "ticket_code" varchar(32) NOT NULL,
  "status" varchar(32) DEFAULT 'PENDING' NOT NULL,
  "amount" numeric(12, 2) NOT NULL,
  "provider_order_id" varchar(128),
  "provider_payment_id" varchar(128),
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);--> statement-breakpoint

CREATE UNIQUE INDEX IF NOT EXISTS "event_tickets_code_uidx" ON "event_tickets" ("ticket_code");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "event_tickets_user_id_idx" ON "event_tickets" ("user_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "event_tickets_event_id_idx" ON "event_tickets" ("event_id");--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "event_tickets_provider_order_idx" ON "event_tickets" ("provider_order_id");
