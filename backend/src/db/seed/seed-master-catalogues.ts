import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import { masterProducts } from "../schema/index.js";
import {
  loadMasterCatalogues,
  masterCatalogImagePath,
} from "./catalogues/load-catalogues.js";

export async function seedMasterCatalogues(
  db: PostgresJsDatabase<Record<string, unknown>>,
) {
  const catalogs = loadMasterCatalogues();
  const rows = catalogs.flatMap((catalog) =>
    catalog.items.map((item) => ({
      sku: item.sku,
      name: item.name,
      brand: item.brand ?? null,
      categorySlug: catalog.categorySlug,
      section: item.section,
      quantityLabel: item.quantityLabel ?? null,
      kind: catalog.kind,
      imageUrl: masterCatalogImagePath(item.image),
      suggestedMrp: item.suggestedMrpRupees.toFixed(2),
      isVeg: item.isVeg ?? null,
      isActive: true,
      updatedAt: new Date(),
    })),
  );

  const chunkSize = 80;
  for (let i = 0; i < rows.length; i += chunkSize) {
    const chunk = rows.slice(i, i + chunkSize);
    await db
      .insert(masterProducts)
      .values(chunk)
      .onConflictDoNothing({ target: masterProducts.sku });
  }

  return rows.length;
}
