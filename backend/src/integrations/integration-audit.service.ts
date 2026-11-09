import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import * as schema from "../db/schema/index.js";
import { integrationAuditEvents } from "../db/schema/integration-billing-baba.js";

type Db = PostgresJsDatabase<typeof schema>;
type AuditActor = "user_jwt" | "platform_hmac" | "partner_hmac" | "system";

export async function recordIntegrationAudit(
  db: Db,
  input: {
    integrationId?: string | null;
    vendorId: string;
    eventType: string;
    actor: AuditActor;
    accountId?: string;
    correlationId?: string;
    metadata?: Record<string, unknown>;
  },
): Promise<void> {
  await db.insert(integrationAuditEvents).values({
    integrationId: input.integrationId ?? null,
    vendorId: input.vendorId,
    eventType: input.eventType,
    actor: input.actor,
    accountId: input.accountId ?? null,
    correlationId: input.correlationId ?? null,
    metadata: input.metadata ?? {},
  });
}
