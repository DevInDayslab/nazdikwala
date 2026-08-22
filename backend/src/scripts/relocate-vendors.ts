import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import {
  DEFAULT_SEED_LAT,
  DEFAULT_SEED_LNG,
  relocateSeedData,
} from "../db/relocate-vendors.js";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

function parseArg(name: string): number | undefined {
  const index = process.argv.indexOf(name);
  if (index === -1 || index + 1 >= process.argv.length) {
    return undefined;
  }
  const value = Number.parseFloat(process.argv[index + 1]!);
  return Number.isFinite(value) ? value : undefined;
}

const targetLat =
  parseArg("--lat") ??
  Number.parseFloat(process.env.SEED_LAT ?? "") ??
  DEFAULT_SEED_LAT;
const targetLng =
  parseArg("--lng") ??
  Number.parseFloat(process.env.SEED_LNG ?? "") ??
  DEFAULT_SEED_LNG;
const baseLat = parseArg("--base-lat") ?? DEFAULT_SEED_LAT;
const baseLng = parseArg("--base-lng") ?? DEFAULT_SEED_LNG;

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

relocateSeedData(db, targetLat, targetLng, baseLat, baseLng)
  .then(({ vendorsUpdated, jobsUpdated }) => {
    console.info(
      `Relocated ${vendorsUpdated} vendors and ${jobsUpdated} jobs around (${targetLat}, ${targetLng})`,
    );
  })
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await client.end();
  });
