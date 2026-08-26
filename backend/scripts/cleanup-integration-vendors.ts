import { eq, ilike, or } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import { vendors } from "../src/db/schema/index.js";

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
        eq(vendors.locality, "Integration Colony"),
      )!,
    );

  if (rows.length === 0) {
    console.info("No integration test vendors to remove.");
    process.exit(0);
  }

  for (const row of rows) {
    await db.delete(vendors).where(eq(vendors.id, row.id));
    console.info(`Deleted integration vendor: ${row.name}`);
  }

  console.info(`Removed ${rows.length} integration test vendor(s).`);
} finally {
  await client.end();
}
