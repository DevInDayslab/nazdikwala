import { isNotNull, isNull, sql } from "drizzle-orm";
import type { PgColumn } from "drizzle-orm/pg-core";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import { haversineDistanceMeters } from "../utils/geo.js";
import { jobs, vendors } from "./schema/index.js";
import { verifyPendingOwnerVendors } from "./verify-pending-vendors.js";

export const DEFAULT_SEED_LAT = 23.2599;
export const DEFAULT_SEED_LNG = 77.4126;
export const RELOCATE_SKIP_METERS = 100;

export type RelocateSeedDataResult = {
  vendorsUpdated: number;
  jobsUpdated: number;
};

type LatLng = { lat: number; lng: number };

export function isInRangeLatLng(lat: number, lng: number) {
  return (
    Number.isFinite(lat) &&
    Number.isFinite(lng) &&
    lat >= -90 &&
    lat <= 90 &&
    lng >= -180 &&
    lng <= 180
  );
}

export function clampLat(lat: number) {
  return Math.min(90, Math.max(-90, lat));
}

export function clampLng(lng: number) {
  return Math.min(180, Math.max(-180, lng));
}

export function centroidOf(points: LatLng[]): LatLng | undefined {
  if (points.length === 0) {
    return undefined;
  }
  return {
    lat: points.reduce((sum, point) => sum + point.lat, 0) / points.length,
    lng: points.reduce((sum, point) => sum + point.lng, 0) / points.length,
  };
}

export function resolveRelocateBase(
  points: LatLng[],
  explicitBaseLat?: number,
  explicitBaseLng?: number,
): LatLng {
  if (
    explicitBaseLat != null &&
    explicitBaseLng != null &&
    Number.isFinite(explicitBaseLat) &&
    Number.isFinite(explicitBaseLng)
  ) {
    return { lat: explicitBaseLat, lng: explicitBaseLng };
  }
  return (
    centroidOf(points.filter((point) => isInRangeLatLng(point.lat, point.lng))) ?? {
      lat: DEFAULT_SEED_LAT,
      lng: DEFAULT_SEED_LNG,
    }
  );
}

export function shouldSkipRelocate(base: LatLng, target: LatLng) {
  return (
    haversineDistanceMeters(base.lat, base.lng, target.lat, target.lng) <
    RELOCATE_SKIP_METERS
  );
}

export function nextRelocatePosition(
  currentLat: number,
  currentLng: number,
  targetLat: number,
  targetLng: number,
  baseLat: number,
  baseLng: number,
): { lat: string; lng: string } {
  if (!isInRangeLatLng(currentLat, currentLng)) {
    return {
      lat: clampLat(targetLat).toFixed(7),
      lng: clampLng(targetLng).toFixed(7),
    };
  }

  return {
    lat: clampLat(targetLat + (currentLat - baseLat)).toFixed(7),
    lng: clampLng(targetLng + (currentLng - baseLng)).toFixed(7),
  };
}

function parseLatLng(latitude: unknown, longitude: unknown): LatLng | undefined {
  const lat = Number.parseFloat(String(latitude));
  const lng = Number.parseFloat(String(longitude));
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    return undefined;
  }
  return { lat, lng };
}

function relocateLatLngSet(
  targetLat: number,
  targetLng: number,
  base: LatLng,
  latCol: PgColumn,
  lngCol: PgColumn,
) {
  return {
    latitude: sql`CASE
      WHEN ${latCol}::double precision BETWEEN -90 AND 90
       AND ${lngCol}::double precision BETWEEN -180 AND 180
      THEN LEAST(90::double precision, GREATEST(-90::double precision,
        ${targetLat}::double precision + (${latCol}::double precision - ${base.lat}::double precision)
      ))::numeric
      ELSE ${targetLat}::numeric
    END`,
    longitude: sql`CASE
      WHEN ${latCol}::double precision BETWEEN -90 AND 90
       AND ${lngCol}::double precision BETWEEN -180 AND 180
      THEN LEAST(180::double precision, GREATEST(-180::double precision,
        ${targetLng}::double precision + (${lngCol}::double precision - ${base.lng}::double precision)
      ))::numeric
      ELSE ${targetLng}::numeric
    END`,
  };
}

export async function relocateVendors(
  db: PostgresJsDatabase<Record<string, unknown>>,
  targetLat: number,
  targetLng: number,
  baseLat?: number,
  baseLng?: number,
) {
  const rows = await db
    .select({ latitude: vendors.latitude, longitude: vendors.longitude })
    .from(vendors)
    .where(isNull(vendors.ownerUserId));
  const points = rows
    .map((row) => parseLatLng(row.latitude, row.longitude))
    .filter((point): point is LatLng => point != null);
  const base = resolveRelocateBase(points, baseLat, baseLng);
  if (points.length === 0 || shouldSkipRelocate(base, { lat: targetLat, lng: targetLng })) {
    return 0;
  }

  const updated = await db
    .update(vendors)
    .set(relocateLatLngSet(targetLat, targetLng, base, vendors.latitude, vendors.longitude))
    .where(isNull(vendors.ownerUserId))
    .returning({ id: vendors.id });
  return updated.length;
}

export async function relocateJobs(
  db: PostgresJsDatabase<Record<string, unknown>>,
  targetLat: number,
  targetLng: number,
  baseLat?: number,
  baseLng?: number,
) {
  const rows = await db
    .select({ latitude: jobs.latitude, longitude: jobs.longitude })
    .from(jobs);
  const points = rows
    .map((row) => parseLatLng(row.latitude, row.longitude))
    .filter((point): point is LatLng => point != null);
  const base = resolveRelocateBase(points, baseLat, baseLng);
  if (points.length === 0 || shouldSkipRelocate(base, { lat: targetLat, lng: targetLng })) {
    return 0;
  }

  const updated = await db
    .update(jobs)
    .set(relocateLatLngSet(targetLat, targetLng, base, jobs.latitude, jobs.longitude))
    .where(isNotNull(jobs.latitude))
    .returning({ id: jobs.id });
  return updated.length;
}

export async function relocateSeedData(
  db: PostgresJsDatabase<Record<string, unknown>>,
  targetLat: number,
  targetLng: number,
  baseLat?: number,
  baseLng?: number,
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
