import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import { users } from "../src/db/schema/index.js";
import { hashPassword } from "../src/utils/password.js";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const email = (
  process.env.ADMIN_EMAIL ?? "admin@nazdikwala.com"
).trim().toLowerCase();
const password = process.env.ADMIN_PASSWORD ?? "Admin@12345";
const phone = process.env.ADMIN_PHONE?.trim() ?? "+910000000001";
const name = process.env.ADMIN_NAME?.trim() ?? "Admin";

if (process.env.API_ENV === "production" && !process.env.ADMIN_PASSWORD) {
  console.error("ADMIN_PASSWORD is required in production");
  process.exit(1);
}

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

const passwordHash = await hashPassword(password);
const existing = await db
  .select()
  .from(users)
  .where(eq(users.email, email))
  .limit(1);

if (existing[0]) {
  if (existing[0].role !== "ADMIN") {
    console.error(
      `Cannot bootstrap admin: ${email} already exists with role ${existing[0].role}`,
    );
    process.exit(1);
  }
  await db
    .update(users)
    .set({ passwordHash, name, updatedAt: new Date() })
    .where(eq(users.id, existing[0].id));
  console.info(`Updated admin credentials for ${email}`);
} else {
  await db.insert(users).values({
    phone,
    email,
    passwordHash,
    name,
    role: "ADMIN",
    isVerified: true,
  });
  console.info(`Created admin user ${email}`);
}

console.info("Admin login ready:");
console.info(`  Email: ${email}`);
console.info(`  Password: ${password}`);
console.info("  URL: http://localhost:3003/admin/login");

await client.end();
