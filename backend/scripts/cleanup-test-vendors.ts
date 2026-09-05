import { eq, ilike, or } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import { vendors } from "../src/db/schema/index.js";
import { isTestVendorName } from "../src/utils/test-vendors.js";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

try {
  const rows = await db
    .select({ id: vendors.id, name: vendors.name })
    .from(vendors)
    .where(
      or(
        ilike(vendors.name, "Integration Shop %"),
        ilike(vendors.name, "Ads Shop %"),
        ilike(vendors.name, "Ads E2E Shop %"),
        ilike(vendors.name, "Coupon Shop %"),
        ilike(vendors.name, "Messaging Shop %"),
        eq(vendors.name, "Catalog Test Shop"),
        eq(vendors.locality, "Integration Colony"),
        eq(vendors.locality, "Test Area"),
      )!,
    );

  const testVendors = rows.filter((row) => isTestVendorName(row.name));

  if (testVendors.length === 0) {
    console.info("No test vendors to remove.");
    process.exit(0);
  }

  for (const row of testVendors) {
    try {
      await db.delete(vendors).where(eq(vendors.id, row.id));
      console.info(`Deleted test vendor: ${row.name}`);
    } catch (error) {
      console.warn(
        `Skipped ${row.name} (linked to orders or other records). It is hidden from discovery.`,
      );
    }
  }

  console.info(`Processed ${testVendors.length} test vendor(s).`);
} finally {
  await client.end();
}
