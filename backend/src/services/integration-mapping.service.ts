import type { BbCatalogItem } from "../clients/billing-baba-catalog.client.js";
import type { VendorProductWithMaster } from "../repositories/integration-sync.repository.js";

export type MappingStatus =
  | "PENDING"
  | "ACTIVE"
  | "UNMAPPED"
  | "CONFLICT"
  | "DISABLED"
  | "ARCHIVED";

export type MatchMethod =
  | "BARCODE_EXACT"
  | "SKU_EXACT"
  | "PHONE_E164_EXACT"
  | "MANUAL"
  | "RECONCILE_CREATE_PEER"
  | "REJECTED_AMBIGUOUS";

const ALLOWED_TRANSITIONS: Record<MappingStatus, MappingStatus[]> = {
  PENDING: ["ACTIVE", "UNMAPPED", "CONFLICT", "DISABLED"],
  ACTIVE: ["DISABLED", "ARCHIVED", "CONFLICT", "UNMAPPED"],
  UNMAPPED: ["ACTIVE", "CONFLICT", "DISABLED", "ARCHIVED", "PENDING"],
  CONFLICT: ["ACTIVE", "UNMAPPED", "DISABLED", "ARCHIVED"],
  DISABLED: ["ACTIVE", "ARCHIVED", "UNMAPPED"],
  ARCHIVED: [],
};

export function assertMappingStatusTransition(
  from: MappingStatus,
  to: MappingStatus,
) {
  if (from === to) {
    return;
  }
  const allowed = ALLOWED_TRANSITIONS[from] ?? [];
  if (!allowed.includes(to)) {
    throw new Error(`Invalid mapping status transition ${from} -> ${to}`);
  }
}

function normalizeKey(value: string | null | undefined): string | null {
  if (!value) {
    return null;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

export type BbItemIndex = {
  byBarcode: Map<string, BbCatalogItem[]>;
  bySku: Map<string, BbCatalogItem[]>;
};

/** ponytail: full BB catalog held in memory for MATCH; upgrade to disk-backed index for large tenants */
export function buildBbItemIndex(items: BbCatalogItem[]): BbItemIndex {
  const byBarcode = new Map<string, BbCatalogItem[]>();
  const bySku = new Map<string, BbCatalogItem[]>();
  for (const item of items) {
    if (item.is_deleted) {
      continue;
    }
    const barcode = normalizeKey(item.barcode);
    if (barcode) {
      const list = byBarcode.get(barcode) ?? [];
      list.push(item);
      byBarcode.set(barcode, list);
    }
    const skuKey = normalizeKey(item.sku);
    if (skuKey) {
      const list = bySku.get(skuKey) ?? [];
      list.push(item);
      bySku.set(skuKey, list);
    }
  }
  return { byBarcode, bySku };
}

export function buildNwBarcodeSkuIndex(products: VendorProductWithMaster[]) {
  const byBarcode = new Map<string, string[]>();
  const bySku = new Map<string, string[]>();
  for (const row of products) {
    const barcode = normalizeKey(row.barcode);
    const sku = normalizeKey(row.sku);
    if (barcode) {
      const list = byBarcode.get(barcode) ?? [];
      list.push(row.productId);
      byBarcode.set(barcode, list);
    }
    if (sku) {
      const list = bySku.get(sku) ?? [];
      list.push(row.productId);
      bySku.set(sku, list);
    }
  }
  return { byBarcode, bySku };
}

export type ProductMatchOutcome = {
  mappingStatus: MappingStatus;
  matchMethod: MatchMethod | null;
  billingBabaItemId: string | null;
  bbItem: BbCatalogItem | null;
};

export function matchProductToBbItem(
  product: VendorProductWithMaster,
  bbIndex: BbItemIndex,
  nwIndex: ReturnType<typeof buildNwBarcodeSkuIndex>,
): ProductMatchOutcome {
  const barcode = normalizeKey(product.barcode);
  const sku = normalizeKey(product.sku);

  if (barcode) {
    const bbHits = bbIndex.byBarcode.get(barcode) ?? [];
    const nwHits = nwIndex.byBarcode.get(barcode) ?? [];
    if (bbHits.length > 1 || nwHits.length > 1) {
      return {
        mappingStatus: "CONFLICT",
        matchMethod: "REJECTED_AMBIGUOUS",
        billingBabaItemId: null,
        bbItem: null,
      };
    }
    if (bbHits.length === 1) {
      return {
        mappingStatus: "ACTIVE",
        matchMethod: "BARCODE_EXACT",
        billingBabaItemId: bbHits[0]!.id,
        bbItem: bbHits[0]!,
      };
    }
  }

  if (sku) {
    const bbHits = bbIndex.bySku.get(sku) ?? [];
    const nwHits = nwIndex.bySku.get(sku) ?? [];
    if (bbHits.length > 1 || nwHits.length > 1) {
      return {
        mappingStatus: "CONFLICT",
        matchMethod: "REJECTED_AMBIGUOUS",
        billingBabaItemId: null,
        bbItem: null,
      };
    }
    if (bbHits.length === 1) {
      return {
        mappingStatus: "ACTIVE",
        matchMethod: "SKU_EXACT",
        billingBabaItemId: bbHits[0]!.id,
        bbItem: bbHits[0]!,
      };
    }
  }

  return {
    mappingStatus: "UNMAPPED",
    matchMethod: null,
    billingBabaItemId: null,
    bbItem: null,
  };
}

export type PricingMetadata = {
  marketplace_pricing_source_override?: string | null;
  effective_marketplace_pricing_source?: string;
  bb_sale_price?: string;
  bb_mrp?: string;
  nw_marketplace_price?: string;
};

export function buildPricingMetadata(input: {
  defaultSource: string;
  override?: string | null;
  nwPrice: string;
  bbItem: BbCatalogItem | null;
}): { pricing: PricingMetadata } {
  const override = input.override ?? null;
  const effective =
    override ?? input.defaultSource;
  const pricing: PricingMetadata = {
    marketplace_pricing_source_override: override,
    effective_marketplace_pricing_source: effective,
    nw_marketplace_price: input.nwPrice,
  };
  if (input.bbItem) {
    pricing.bb_sale_price = input.bbItem.sale_price;
    if (input.bbItem.mrp) {
      pricing.bb_mrp = input.bbItem.mrp;
    }
  }
  return { pricing };
}

export const MARKETPLACE_PRICING_SOURCES = ["BILLING_BABA", "NAZDIKWALA"] as const;

export function parseDefaultPricingSource(
  settings: Record<string, unknown> | null | undefined,
): string {
  const raw = settings?.default_marketplace_pricing_source;
  if (raw === "NAZDIKWALA" || raw === "BILLING_BABA") {
    return raw;
  }
  return "BILLING_BABA";
}

export function parseAutoMarkOutOfStockWhenZero(
  settings: Record<string, unknown> | null | undefined,
): boolean {
  return settings?.auto_mark_out_of_stock_when_zero === true;
}

export function billingBabaAvailableToSellQuantity(
  stock: { availableToSellQuantity?: string | null } | null | undefined,
): number | null {
  const raw = stock?.availableToSellQuantity;
  if (raw == null || raw === "") {
    return null;
  }
  const n = Number(raw);
  return Number.isFinite(n) ? n : null;
}
