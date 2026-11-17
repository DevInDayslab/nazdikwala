import type { BbCatalogItem } from "../clients/billing-baba-catalog.client.js";

/** Absolute URLs pass through; API-relative paths are rooted at the Billing Baba API base. */
export function resolveBbCatalogImageUrl(
  billingBabaApiBaseUrl: string,
  url: string | null | undefined,
): string | null {
  const trimmed = url?.trim();
  if (!trimmed) {
    return null;
  }
  if (trimmed.startsWith("http://") || trimmed.startsWith("https://")) {
    return trimmed;
  }
  const base = billingBabaApiBaseUrl.replace(/\/$/, "");
  if (trimmed.startsWith("/")) {
    return `${base}${trimmed}`;
  }
  return `${base}/${trimmed}`;
}

export type BbImportCandidate = {
  billing_baba_item_id: string;
  name: string;
  barcode: string | null;
  sku: string | null;
  base_unit: string;
  bb_sale_price_minor: number;
  bb_mrp_minor: number;
  suggested_price_minor: number;
  suggested_mrp_minor: number;
  image_url: string | null;
  already_mapped: false;
};

export function filterBbCatalogImportCandidates(
  bbItems: BbCatalogItem[],
  mappedBbItemIds: ReadonlySet<string>,
  options?: {
    cursor?: string | null;
    limit?: number;
    billingBabaApiBaseUrl?: string;
  },
): { data: BbImportCandidate[]; next_cursor: string | null } {
  const limit = Math.min(Math.max(options?.limit ?? 50, 1), 100);
  const cursor = options?.cursor?.trim() || null;
  const eligible = bbItems.filter((item) => {
    if (item.is_deleted) {
      return false;
    }
    if (mappedBbItemIds.has(item.id)) {
      return false;
    }
    if (item.status && item.status.toLowerCase() !== "active") {
      return false;
    }
    return true;
  });
  eligible.sort((a, b) => a.id.localeCompare(b.id));
  let startIndex = 0;
  if (cursor) {
    const idx = eligible.findIndex((row) => row.id > cursor);
    startIndex = idx === -1 ? eligible.length : idx;
  }
  const sliced = eligible.slice(startIndex, startIndex + limit);
  const data = sliced.map((item) =>
    serializeCandidate(item, options?.billingBabaApiBaseUrl),
  );
  const next_cursor =
    startIndex + limit < eligible.length
      ? (sliced[sliced.length - 1]?.billing_baba_item_id ?? null)
      : null;
  return { data, next_cursor };
}

function moneyMinor(value: string | number | null | undefined): number {
  if (value == null || value === "") {
    return 0;
  }
  const amount = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(amount)) {
    return 0;
  }
  return Math.round(amount * 100);
}

function serializeCandidate(
  item: BbCatalogItem,
  billingBabaApiBaseUrl?: string,
): BbImportCandidate {
  const saleMinor = moneyMinor(item.sale_price);
  const mrpMinor = moneyMinor(item.mrp ?? item.sale_price);
  const rawImage = item.media?.[0]?.url?.trim() || null;
  const imageUrl =
    rawImage && billingBabaApiBaseUrl
      ? resolveBbCatalogImageUrl(billingBabaApiBaseUrl, rawImage)
      : rawImage;
  return {
    billing_baba_item_id: item.id,
    name: item.name,
    barcode: item.barcode ?? null,
    sku: item.sku ?? null,
    base_unit: item.base_unit,
    bb_sale_price_minor: saleMinor,
    bb_mrp_minor: mrpMinor,
    suggested_price_minor: saleMinor,
    suggested_mrp_minor: Math.max(mrpMinor, saleMinor),
    image_url: imageUrl,
    already_mapped: false,
  };
}