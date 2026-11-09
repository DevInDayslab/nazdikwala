import type { Env } from "../config/env.js";
import { bbFetch } from "./billing-baba.client.js";
import { IntegrationError, integrationError } from "../utils/errors.js";
import { MOCK_BB_ITEMS_PATH } from "../mocks/billing-baba-fetch-mock.js";
import { signPartnerPayload } from "../utils/partner-hmac.js";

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
const BB_TIMEOUT_MS = 30_000;

function sleep(ms: number) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function integrationsCatalogUrl(config: Env, query: string): string {
  const base =
    config.billingBabaIntegrationsBaseUrl ||
    "http://billing-baba.test/api/integrations/v1";
  return `${base.replace(/\/$/, "")}${MOCK_BB_ITEMS_PATH}?${query}`;
}

async function mockBbCatalogFetch(
  config: Env,
  partner: { integrationId: string; secret: string },
  query: string,
): Promise<Response> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), BB_TIMEOUT_MS);
  try {
    const headers: Record<string, string> = {
      "content-type": "application/json",
    };
    const body = "";
    const { timestamp, signature, nonce } = signPartnerPayload(
      partner.secret,
      body,
    );
    headers["X-Integration-Timestamp"] = timestamp;
    headers["X-Integration-Signature"] = signature;
    headers["X-Integration-Nonce"] = nonce;
    headers["X-Integration-Integration-Id"] = partner.integrationId;
    return await fetch(integrationsCatalogUrl(config, query), {
      method: "GET",
      headers,
      signal: controller.signal,
    });
  } finally {
    clearTimeout(timeout);
  }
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

  const useIntegrationsItemsPath = Boolean(
    config.billingBabaIntegrationsBaseUrl,
  );
  const frozenPath = `/integrations/nazdikwala/catalog/items?${params.toString()}`;

  let lastError: unknown;
  for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
    try {
      const response = useIntegrationsItemsPath
        ? await mockBbCatalogFetch(config, partner, params.toString())
        : await bbFetch(
            config,
            frozenPath,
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
        throw integrationError(
          json.error?.message ?? "Billing Baba catalog request failed",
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
