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

  const updated = await db
    .update(vendors)
    .set({ verificationStatus: "VERIFIED" })
    .where(
      and(
        eq(vendors.verificationStatus, "PENDING"),
        isNotNull(vendors.ownerUserId),
      ),
    )
    .returning({ id: vendors.id });
  return updated.length;
}
