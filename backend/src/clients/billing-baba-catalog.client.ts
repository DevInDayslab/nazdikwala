import type { Env } from "../config/env.js";
import { bbFetch } from "./billing-baba.client.js";
import { IntegrationError, integrationError } from "../utils/errors.js";

export type BbCatalogItem = {
  id: string;
  barcode: string | null;
  sku?: string | null;
  name: string;
  updated_at: string;
  status: string;
  base_unit: string;
  sale_price: string;
  media?: Array<{ id: string; url?: string; storage_key?: string }>;
  /** Legacy reconcile fields */
  mrp?: string | null;
  item_units?: Array<{
    unit_name: string;
    conversion_factor: string;
  }>;
  has_stock_tracking?: boolean;
  is_deleted?: boolean;
};

export type BbCatalogPage = {
  data: BbCatalogItem[];
  nextCursor: string | null;
};

const MAX_ATTEMPTS = 3;

function sleep(ms: number) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export async function billingBabaListCatalogItems(
  config: Env,
  partner: { integrationId: string; secret: string },
  query: { cursor?: string; limit?: number; updatedSince?: string },
): Promise<BbCatalogPage> {
  const limit = Math.min(Math.max(query.limit ?? 100, 1), 100);
  const params = new URLSearchParams({ limit: String(limit) });
  if (query.cursor) {
    params.set("cursor", query.cursor);
  }
  if (query.updatedSince) {
    params.set("updated_since", query.updatedSince);
  }

  const path = `/integrations/nazdikwala/catalog/items?${params.toString()}`;

  let lastError: unknown;
  for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
    try {
      const response = await bbFetch(
        config,
        path,
        { method: "GET" },
        partner,
      );
      const json = (await response.json().catch(() => ({}))) as {
        data?: BbCatalogItem[];
        next_cursor?: string | null;
        error?: { code?: string; message?: string; retryable?: boolean };
      };
      if (!response.ok) {
        const retryable =
          json.error?.retryable ??
          (response.status >= 500 || response.status === 429);
        if (retryable && attempt < MAX_ATTEMPTS) {
          await sleep(250 * attempt);
          continue;
        }
        const peerMessage = json.error?.message?.trim();
        const detail =
          peerMessage === "An unexpected error occurred"
            ? "Billing Baba catalog API failed (often a GET body handling bug on an older Billing Baba deploy). Update Billing Baba production and retry."
            : (peerMessage ?? "Billing Baba catalog request failed");
        throw integrationError(
          detail,
          response.status >= 500 ? 503 : response.status,
          json.error?.code ?? "BILLING_BABA_CATALOG_ERROR",
          retryable,
        );
      }
      return {
        data: json.data ?? [],
        nextCursor: json.next_cursor ?? null,
      };
    } catch (error) {
      lastError = error;
      if (error instanceof IntegrationError && attempt < MAX_ATTEMPTS) {
        const retryable =
          "retryable" in error && (error as { retryable?: boolean }).retryable;
        if (retryable) {
          await sleep(250 * attempt);
          continue;
        }
      }
      if (attempt >= MAX_ATTEMPTS) {
        throw error;
      }
    }
  }
  throw lastError instanceof Error
    ? lastError
    : integrationError(
        "Billing Baba catalog unavailable",
        503,
        "BILLING_BABA_UNAVAILABLE",
        true,
      );
}

export async function fetchAllBbCatalogItems(
  config: Env,
  partner: { integrationId: string; secret: string },
  startCursor?: string | null,
): Promise<{ items: BbCatalogItem[]; lastCursor: string | null }> {
  const items: BbCatalogItem[] = [];
  let cursor = startCursor ?? undefined;
  let lastCursor: string | null = null;
  for (;;) {
    const page = await billingBabaListCatalogItems(config, partner, {
      cursor,
      limit: 100,
    });
    items.push(...page.data);
    lastCursor = page.nextCursor;
    if (!page.nextCursor) {
      break;
    }
    cursor = page.nextCursor;
  }
  return { items, lastCursor };
}

// ponytail: per-process TTL cache; multi-instance deploy can serve catalog up to TTL stale — shorten TTL or external cache if that matters.
const bbCatalogCache = new Map<
  string,
  { items: BbCatalogItem[]; fetchedAt: number }
>();
const BB_CATALOG_CACHE_TTL_MS = 90_000;

export async function fetchBbCatalogItemsCached(
  config: Env,
  partner: { integrationId: string; secret: string },
): Promise<BbCatalogItem[]> {
  const now = Date.now();
  const cached = bbCatalogCache.get(partner.integrationId);
  if (cached && now - cached.fetchedAt < BB_CATALOG_CACHE_TTL_MS) {
    return cached.items;
  }
  const { items } = await fetchAllBbCatalogItems(config, partner);
  bbCatalogCache.set(partner.integrationId, { items, fetchedAt: now });
  return items;
}

export function invalidateBbCatalogCache(integrationId: string) {
  bbCatalogCache.delete(integrationId);
}