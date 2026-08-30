import postgres from "postgres";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  throw new Error("DATABASE_URL is required");
}

const sql = postgres(databaseUrl, { max: 1 });

await sql`ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "password_hash" varchar(255)`;
await sql`
  CREATE UNIQUE INDEX IF NOT EXISTS "users_email_unique_idx"
  ON "users" (lower("email"))
  WHERE "email" IS NOT NULL
`;

const columns = await sql`
  SELECT column_name
  FROM information_schema.columns
  WHERE table_name = 'users' AND column_name = 'password_hash'
`;
console.log("password_hash column ready:", columns.length > 0);

await sql.end();
