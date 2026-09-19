import { readdirSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export type MasterCatalogKind = "product" | "dish" | "service";

export type MasterCatalogItem = {
  sku: string;
  name: string;
  brand?: string;
  section: string;
  quantityLabel?: string;
  suggestedMrpRupees: number;
  image: string;
  isVeg?: boolean;
};

export type MasterCatalogFile = {
  categorySlug: string;
  kind: MasterCatalogKind;
  filters: string[];
  items: MasterCatalogItem[];
};

const cataloguesDir = dirname(fileURLToPath(import.meta.url));

export function masterCatalogImagePath(image: string) {
  return `/static/master-catalog/${image}.png`;
}

export function loadMasterCatalogues(): MasterCatalogFile[] {
  const files = readdirSync(cataloguesDir)
    .filter((name) => name.endsWith(".json"))
    .sort();

  return files.map((name) => {
    const raw = readFileSync(join(cataloguesDir, name), "utf8");
    const parsed = JSON.parse(raw) as MasterCatalogFile;
    if (!parsed.categorySlug || !Array.isArray(parsed.items)) {
      throw new Error(`Invalid catalogue file ${name}`);
    }
    return parsed;
  });
}

export function assertMasterCatalogues(catalogs = loadMasterCatalogues()) {
  const skus = new Set<string>();
  for (const catalog of catalogs) {
    if (catalog.items.length === 0) {
      throw new Error(`${catalog.categorySlug} has no items`);
    }
    for (const item of catalog.items) {
      if (!item.sku || !item.name || !item.section || !item.image) {
        throw new Error(`Incomplete item in ${catalog.categorySlug}`);
      }
      if (skus.has(item.sku)) {
        throw new Error(`Duplicate sku ${item.sku}`);
      }
      skus.add(item.sku);
      if (!catalog.filters.includes(item.section)) {
        throw new Error(
          `${catalog.categorySlug}: section ${item.section} missing from filters`,
        );
      }
    }
  }
  return { catalogs, skuCount: skus.size };
}
