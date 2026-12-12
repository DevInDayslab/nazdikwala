ALTER TABLE "vendors"
ADD COLUMN IF NOT EXISTS "order_popup_alerts_enabled" boolean DEFAULT true NOT NULL;

ALTER TABLE "vendors"
ADD COLUMN IF NOT EXISTS "order_inbox_notifications_enabled" boolean DEFAULT true NOT NULL;
