/**
 * ponytail: one-off ops script; clears vendor catalog + BB product mappings for re-import.
 * Usage: bun run src/scripts/clear-vendor-catalog-by-phone.ts <phone>
 */
import { and, eq, sql } from "drizzle-orm";

import { getDb, closeDb } from "../db/index.js";
import {
  integrationEntityMappings,
  products,
  users,
  vendorIntegrations,
  vendors,
} from "../db/schema/index.js";

const rawPhone = process.argv[2];
if (!rawPhone) {
  console.error("Usage: bun run src/scripts/clear-vendor-catalog-by-phone.ts <phone>");
  process.exit(1);
}

const digits = rawPhone.replace(/\D/g, "");
const phoneTail = digits.slice(-10);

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

  const vendorRows = await db
    .select({
      vendorId: vendors.id,
      vendorName: vendors.name,
      userId: users.id,
      phone: users.phone,
    })
    .from(users)
    .innerJoin(vendors, eq(vendors.ownerUserId, users.id))
    .where(
      sql`regexp_replace(${users.phone}, '[^0-9]', '', 'g') LIKE ${"%" + phoneTail}`,
    );

  if (vendorRows.length === 0) {
    console.error(JSON.stringify({ error: "no_vendor", phoneTail }));
    process.exit(2);
  }
  if (vendorRows.length > 1) {
    console.error(
      JSON.stringify({
        error: "multiple_vendors",
        vendors: vendorRows.map((r) => ({
          vendorId: r.vendorId,
          name: r.vendorName,
          phone: r.phone,
        })),
      }),
    );
    process.exit(3);
  }

  const { vendorId, vendorName, phone } = vendorRows[0]!;
  console.log("Clearing catalog for:", { vendorId, vendorName, phone });

  const deactivated = await db
    .update(products)
    .set({
      isActive: false,
      isAvailable: false,
      updatedAt: new Date(),
    })
    .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)))
    .returning({ id: products.id });

  const integrationRows = await db
    .select({
      integrationId: vendorIntegrations.integrationId,
      rowId: vendorIntegrations.id,
    })
    .from(vendorIntegrations)
    .where(eq(vendorIntegrations.vendorId, vendorId));

  let mappingsRemoved = 0;
  for (const row of integrationRows) {
    if (!row.integrationId) continue;
    const removed = await db
      .delete(integrationEntityMappings)
      .where(
        and(
          eq(integrationEntityMappings.integrationId, row.integrationId),
          eq(integrationEntityMappings.entityType, "PRODUCT_ITEM"),
        ),
      )
      .returning({ id: integrationEntityMappings.id });
    mappingsRemoved += removed.length;
  }

  console.log(
    JSON.stringify(
      {
        vendorId,
        productsDeactivated: deactivated.length,
        productMappingsRemoved: mappingsRemoved,
      },
      null,
      2,
    ),
  );
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => closeDb());