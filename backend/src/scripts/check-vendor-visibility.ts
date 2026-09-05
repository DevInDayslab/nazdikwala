import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import { verifyPendingOwnerVendors } from "../db/verify-pending-vendors.js";
import { vendors } from "../db/schema/index.js";
import { isTestVendorName } from "../utils/test-vendors.js";
import { isNotNull } from "drizzle-orm";

const DEFAULT_LAT = Number.parseFloat(process.env.SEED_LAT ?? "23.2599");
const DEFAULT_LNG = Number.parseFloat(process.env.SEED_LNG ?? "77.4126");
const RADIUS_METERS = Number.parseInt(process.env.CHECK_RADIUS_METERS ?? "50000", 10);

function haversineDistanceMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number,
): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * 6371000 * Math.asin(Math.sqrt(a));
}

function isIntegrationTestVendor(name: string) {
  return isTestVendorName(name);
}

function parseArg(name: string): string | undefined {
  const index = process.argv.indexOf(name);
  if (index === -1 || index + 1 >= process.argv.length) {
    return undefined;
  }
  return process.argv[index + 1];
}

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const lat = Number.parseFloat(parseArg("--lat") ?? String(DEFAULT_LAT));
const lng = Number.parseFloat(parseArg("--lng") ?? String(DEFAULT_LNG));
const autoVerify = process.argv.includes("--verify");

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

async function main() {
  if (autoVerify && process.env.API_ENV !== "production") {
    const verified = await verifyPendingOwnerVendors(db);
    if (verified > 0) {
      console.info(`Auto-verified ${verified} pending vendor-owned shop(s).`);
    }
  }

  const registered = await db
    .select({
      id: vendors.id,
      name: vendors.name,
      verificationStatus: vendors.verificationStatus,
      vendorKind: vendors.vendorKind,
      latitude: vendors.latitude,
      longitude: vendors.longitude,
      locality: vendors.locality,
      phone: vendors.phone,
      createdAt: vendors.createdAt,
    })
    .from(vendors)
    .where(isNotNull(vendors.ownerUserId))
    .orderBy(vendors.createdAt);

  const visible: string[] = [];
  const hidden: Array<{ name: string; reasons: string[] }> = [];

  for (const vendor of registered) {
    const reasons: string[] = [];
    const vendorLat = Number.parseFloat(String(vendor.latitude));
    const vendorLng = Number.parseFloat(String(vendor.longitude));

    if (vendor.verificationStatus !== "VERIFIED") {
      reasons.push(`verificationStatus=${vendor.verificationStatus}`);
    }

    if (!Number.isFinite(vendorLat) || !Number.isFinite(vendorLng)) {
      reasons.push("missing coordinates");
    } else {
      const distanceMeters = haversineDistanceMeters(lat, lng, vendorLat, vendorLng);
      if (distanceMeters > RADIUS_METERS) {
        reasons.push(
          `outside radius (${Math.round(distanceMeters)}m > ${RADIUS_METERS}m)`,
        );
      }
    }

    if (process.env.API_ENV !== "production" && isIntegrationTestVendor(vendor.name)) {
      reasons.push("integration test vendor (filtered in dev discovery)");
    }

    const label = `${vendor.name} (${vendor.phone ?? "no phone"})`;
    if (reasons.length === 0) {
      visible.push(label);
    } else {
      hidden.push({ name: label, reasons });
    }
  }

  console.info("");
  console.info(
    `Vendor shop visibility check at (${lat}, ${lng}), radius ${RADIUS_METERS}m`,
  );
  console.info(`API_ENV=${process.env.API_ENV ?? "local"}`);
  console.info(`Registered vendor shops: ${registered.length}`);
  console.info(`Visible in customer discovery: ${visible.length}`);
  console.info("");

  if (visible.length > 0) {
    console.info("Visible:");
    for (const name of visible) {
      console.info(`  ✓ ${name}`);
    }
  }

  if (hidden.length > 0) {
    console.info("");
    console.info("Not visible:");
    for (const entry of hidden) {
      console.info(`  ✗ ${entry.name}`);
      for (const reason of entry.reasons) {
        console.info(`      - ${reason}`);
      }
    }
  }

  if (hidden.length > 0) {
    process.exitCode = 1;
  }
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await client.end();
  });
