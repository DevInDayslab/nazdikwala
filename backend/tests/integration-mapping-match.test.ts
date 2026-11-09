import { describe, expect, it } from "bun:test";

import type { BbCatalogItem } from "../src/clients/billing-baba-catalog.client.js";
import {
  buildBbItemIndex,
  buildNwBarcodeSkuIndex,
  matchProductToBbItem,
} from "../src/services/integration-mapping.service.js";

const bbItem = (
  id: string,
  barcode: string | null,
  sku?: string | null,
): BbCatalogItem => ({
  id,
  name: `Item ${id}`,
  barcode,
  sku: sku ?? null,
  sale_price: "10.0000",
  base_unit: "piece",
  updated_at: "2026-01-01T00:00:00.000Z",
  status: "ACTIVE",
  is_deleted: false,
});

describe("integration mapping match", () => {
  it("matches barcode exactly", () => {
    const items = [bbItem("bb-1", "8901234567890")];
    const bbIndex = buildBbItemIndex(items);
    const nwIndex = buildNwBarcodeSkuIndex([
      {
        productId: "nw-1",
        masterProductId: "m-1",
        barcode: "8901234567890",
        sku: null,
        price: "10",
      },
    ]);
    const outcome = matchProductToBbItem(
      {
        productId: "nw-1",
        masterProductId: "m-1",
        barcode: "8901234567890",
        sku: null,
        price: "10",
      },
      bbIndex,
      nwIndex,
    );
    expect(outcome.mappingStatus).toBe("ACTIVE");
    expect(outcome.matchMethod).toBe("BARCODE_EXACT");
    expect(outcome.billingBabaItemId).toBe("bb-1");
  });

  it("falls back to SKU when barcode missing", () => {
    const items = [bbItem("bb-2", null, "SKU-ABC")];
    const bbIndex = buildBbItemIndex(items);
    const nwIndex = buildNwBarcodeSkuIndex([
      {
        productId: "nw-2",
        masterProductId: "m-2",
        barcode: null,
        sku: "SKU-ABC",
        price: "12",
      },
    ]);
    const outcome = matchProductToBbItem(
      {
        productId: "nw-2",
        masterProductId: "m-2",
        barcode: null,
        sku: "SKU-ABC",
        price: "12",
      },
      bbIndex,
      nwIndex,
    );
    expect(outcome.mappingStatus).toBe("ACTIVE");
    expect(outcome.matchMethod).toBe("SKU_EXACT");
  });

  it("flags ambiguous barcode as conflict", () => {
    const items = [
      bbItem("bb-a", "111"),
      bbItem("bb-b", "111"),
    ];
    const bbIndex = buildBbItemIndex(items);
    const nwIndex = buildNwBarcodeSkuIndex([
      {
        productId: "nw-3",
        masterProductId: null,
        barcode: "111",
        sku: null,
        price: "1",
      },
    ]);
    const outcome = matchProductToBbItem(
      {
        productId: "nw-3",
        masterProductId: null,
        barcode: "111",
        sku: null,
        price: "1",
      },
      bbIndex,
      nwIndex,
    );
    expect(outcome.mappingStatus).toBe("CONFLICT");
    expect(outcome.matchMethod).toBe("REJECTED_AMBIGUOUS");
  });

  it("does not match on name-only BB metadata", () => {
    const items = [bbItem("bb-name", null, null)];
    const bbIndex = buildBbItemIndex(items);
    const nwIndex = buildNwBarcodeSkuIndex([
      {
        productId: "nw-4",
        masterProductId: null,
        barcode: null,
        sku: null,
        price: "5",
      },
    ]);
    const outcome = matchProductToBbItem(
      {
        productId: "nw-4",
        masterProductId: null,
        barcode: null,
        sku: null,
        price: "5",
      },
      bbIndex,
      nwIndex,
    );
    expect(outcome.mappingStatus).toBe("UNMAPPED");
    expect(outcome.matchMethod).toBeNull();
  });
});
