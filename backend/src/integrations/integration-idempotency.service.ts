import crypto from "node:crypto";
import { and, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import * as schema from "../db/schema/index.js";
import { integrationIdempotencyKeys } from "../db/schema/integration-billing-baba.js";

type Db = PostgresJsDatabase<typeof schema>;

export async function findIdempotentResponse<T>(
  db: Db,
  scope: string,
  idempotencyKey: string,
  requestHash: string,
): Promise<T | null> {
  const [row] = await db
    .select()
    .from(integrationIdempotencyKeys)
    .where(
      and(
        eq(integrationIdempotencyKeys.scope, scope),
        eq(integrationIdempotencyKeys.idempotencyKey, idempotencyKey),
      ),
    )
    .limit(1);
  if (!row || row.requestHash !== requestHash) {
    return null;
  }
  return row.responseJson as T;
}

export async function storeIdempotentResponse(
  db: Db,
  input: {
    scope: string;
    idempotencyKey: string;
    requestHash: string;
    response: unknown;
    vendorId?: string;
    integrationId?: string;
  },
): Promise<void> {
  await db
    .insert(integrationIdempotencyKeys)
    .values({
      scope: input.scope,
      idempotencyKey: input.idempotencyKey,
      requestHash: input.requestHash,
      responseJson: input.response,
      vendorId: input.vendorId ?? null,
      integrationId: input.integrationId ?? null,
    })
    .onConflictDoNothing();
}

export function hashRequestBody(body: unknown): string {
  return crypto
    .createHash("sha256")
    .update(JSON.stringify(body))
    .digest("hex");
}
