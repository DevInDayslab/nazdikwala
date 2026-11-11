/**
 * ponytail: one-off ops script; delete after use or keep for support.
 * Admin panel equivalent: POST /admin/vendors/:id/verification { status: "VERIFIED" }
 */
import { eq, sql } from "drizzle-orm";

import { getDb } from "../db/index.js";
import { users, vendors } from "../db/schema/index.js";

const PHONE_SUFFIX = "9889010158";

async function main() {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    console.error("DATABASE_URL is required");
    process.exit(1);
  }

  const db = getDb(databaseUrl);
  if (!db) {
    console.error("Could not connect to database");
    process.exit(1);
  }

  const rows = await db
    .select({
      userId: users.id,
      userPhone: users.phone,
      userRole: users.role,
      vendorId: vendors.id,
      vendorName: vendors.name,
      verificationStatus: vendors.verificationStatus,
      nazdikwalaId: vendors.uniqueNazdikwalaId,
    })
    .from(users)
    .leftJoin(vendors, eq(vendors.ownerUserId, users.id))
    .where(
      sql`regexp_replace(${users.phone}, '[^0-9]', '', 'g') LIKE ${"%" + PHONE_SUFFIX}`,
    );

  const ownedShops = rows.filter((r) => r.vendorId != null);

  if (ownedShops.length === 0) {
    console.log(JSON.stringify({ error: "no_match", userRows: rows.length }, null, 2));
    process.exit(2);
  }

  if (ownedShops.length > 1) {
    console.log(
      JSON.stringify(
        {
          error: "multiple_shops",
          shops: ownedShops.map((s) => ({
            id: s.vendorId,
            name: s.vendorName,
            verificationStatus: s.verificationStatus,
          })),
        },
        null,
        2,
      ),
    );
    process.exit(3);
  }

  const shop = ownedShops[0]!;
  const before = {
    shopId: shop.vendorId,
    name: shop.vendorName,
    verificationStatus: shop.verificationStatus,
    nazdikwalaId: shop.nazdikwalaId,
    userPhone: shop.userPhone,
    userRole: shop.userRole,
  };
  console.log(JSON.stringify({ step: "before", ...before }, null, 2));

  if (shop.verificationStatus === "VERIFIED") {
    console.log(JSON.stringify({ step: "after", unchanged: true, ...before }, null, 2));
    process.exit(0);
  }

  const updated = await db
    .update(vendors)
    .set({
      verificationStatus: "VERIFIED",
      updatedAt: new Date(),
    })
    .where(eq(vendors.id, shop.vendorId!))
    .returning({
      id: vendors.id,
      name: vendors.name,
      verificationStatus: vendors.verificationStatus,
    });

  console.log(
    JSON.stringify(
      {
        step: "after",
        shopId: updated[0]?.id,
        name: updated[0]?.name,
        verificationStatus: updated[0]?.verificationStatus,
      },
      null,
      2,
    ),
  );
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
