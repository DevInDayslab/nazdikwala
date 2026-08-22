import { eq, inArray, or, sql } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import { otpChallenges, users } from "../src/db/schema/identity.js";

const rawPhone = process.argv[2];
if (!rawPhone) {
  console.error("Usage: bun run scripts/delete-user-by-phone.ts <phone>");
  process.exit(1);
}

const digits = rawPhone.replace(/\D/g, "");
const phones = [
  `+91${digits.length === 12 && digits.startsWith("91") ? digits.slice(2) : digits}`,
  digits,
  digits.length === 10 ? `91${digits}` : digits,
];

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

try {
  const found = await db.select().from(users).where(inArray(users.phone, phones));

  if (found.length === 0) {
    const similar = await db.execute(
      sql`select id, phone, name, role from users where phone like ${`%${digits.slice(-10)}%`}`,
    );
    console.log("No exact match. Similar rows:", similar);
    process.exit(0);
  }

  for (const user of found) {
    console.log("Deleting user:", {
      id: user.id,
      phone: user.phone,
      name: user.name,
      role: user.role,
    });

    await db
      .delete(otpChallenges)
      .where(or(...phones.map((phone) => eq(otpChallenges.phone, phone))));

    await db.delete(users).where(eq(users.id, user.id));
    console.log(`Deleted user ${user.id}`);
  }

  console.log("Done");
} finally {
  await client.end();
}
