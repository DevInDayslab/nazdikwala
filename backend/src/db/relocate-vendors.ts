import { eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import { jobs, vendors } from "./schema/index.js";
import { verifyPendingOwnerVendors } from "./verify-pending-vendors.js";

export const DEFAULT_SEED_LAT = 23.2599;
export const DEFAULT_SEED_LNG = 77.4126;

export type RelocateSeedDataResult = {
  vendorsUpdated: number;
  jobsUpdated: number;
};

export async function relocateVendors(
  db: PostgresJsDatabase<Record<string, unknown>>,
  targetLat: number,
  targetLng: number,
  baseLat = DEFAULT_SEED_LAT,
  baseLng = DEFAULT_SEED_LNG,
) {
  const rows = await db.select().from(vendors);
  let updated = 0;

  for (const vendor of rows) {
    const currentLat = Number.parseFloat(String(vendor.latitude));
    const currentLng = Number.parseFloat(String(vendor.longitude));
    if (!Number.isFinite(currentLat) || !Number.isFinite(currentLng)) {
      continue;
    }

    const latOffset = currentLat - baseLat;
    const lngOffset = currentLng - baseLng;
    const nextLat = (targetLat + latOffset).toFixed(7);
    const nextLng = (targetLng + lngOffset).toFixed(7);

    await db
      .update(vendors)
      .set({ latitude: nextLat, longitude: nextLng })
      .where(eq(vendors.id, vendor.id));
    updated += 1;
  }

  return updated;
}

export async function relocateJobs(
  db: PostgresJsDatabase<Record<string, unknown>>,
  targetLat: number,
  targetLng: number,
  baseLat = DEFAULT_SEED_LAT,
  baseLng = DEFAULT_SEED_LNG,
) {
  const rows = await db.select().from(jobs);
  let updated = 0;

  for (const job of rows) {
    if (job.latitude == null || job.longitude == null) {
      continue;
    }

    const currentLat = Number.parseFloat(String(job.latitude));
    const currentLng = Number.parseFloat(String(job.longitude));
    if (!Number.isFinite(currentLat) || !Number.isFinite(currentLng)) {
      continue;
    }

    const latOffset = currentLat - baseLat;
    const lngOffset = currentLng - baseLng;
    const nextLat = (targetLat + latOffset).toFixed(7);
    const nextLng = (targetLng + lngOffset).toFixed(7);

    await db
      .update(jobs)
      .set({ latitude: nextLat, longitude: nextLng })
      .where(eq(jobs.id, job.id));
    updated += 1;
  }

  return updated;
}

export async function relocateSeedData(
  db: PostgresJsDatabase<Record<string, unknown>>,
  targetLat: number,
  targetLng: number,
  baseLat = DEFAULT_SEED_LAT,
  baseLng = DEFAULT_SEED_LNG,
): Promise<RelocateSeedDataResult> {
  const vendorsUpdated = await relocateVendors(
    db,
    targetLat,
    targetLng,
    baseLat,
    baseLng,
  );
  const jobsUpdated = await relocateJobs(
    db,
    targetLat,
    targetLng,
    baseLat,
    baseLng,
  );
  await verifyPendingOwnerVendors(db);

  return { vendorsUpdated, jobsUpdated };
}
