import { describe, expect, it } from "bun:test";

import type { BbCatalogItem } from "../src/clients/billing-baba-catalog.client.js";
import { filterBbCatalogImportCandidates } from "../src/services/integration-catalog-import.js";

const item = (id: string): BbCatalogItem => ({
  id,
  name: `Item ${id}`,
  barcode: null,
  sale_price: "10.00",
  base_unit: "piece",
  updated_at: "2026-01-01T00:00:00.000Z",
  status: "active",
  is_deleted: false,
});

describe("filterBbCatalogImportCandidates", () => {
  it("excludes mapped and deleted items", () => {
    const items = [item("a"), item("b"), { ...item("c"), is_deleted: true }];
    const mapped = new Set(["b"]);
    const page = filterBbCatalogImportCandidates(items, mapped, { limit: 10 });
    expect(page.data.map((row) => row.billing_baba_item_id)).toEqual(["a"]);
    expect(page.data[0]?.suggested_price_minor).toBe(1000);
  });
});