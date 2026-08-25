import { and, eq, isNotNull } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import { vendors } from "./schema/index.js";

/**
 * In non-production environments, vendor-registered shops should be discoverable
 * without admin approval. Promote owner-owned PENDING vendors to VERIFIED.
 */
export async function verifyPendingOwnerVendors(
  db: PostgresJsDatabase<Record<string, unknown>>,
): Promise<number> {
  if (process.env.API_ENV === "production") {
    return 0;
  }

  const pending = await db
    .select({ id: vendors.id })
    .from(vendors)
    .where(
      and(
        eq(vendors.verificationStatus, "PENDING"),
        isNotNull(vendors.ownerUserId),
      ),
    );

  let updated = 0;
  for (const row of pending) {
    await db
      .update(vendors)
      .set({ verificationStatus: "VERIFIED" })
      .where(eq(vendors.id, row.id));
    updated += 1;
  }

  return updated;
}
