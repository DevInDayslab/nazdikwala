import type { Env } from "../config/env.js";
import { bbFetch } from "./billing-baba.client.js";
import { IntegrationError, integrationError } from "../utils/errors.js";

export type BbAvailabilityRow = {
  billing_baba_item_id: string;
  available_to_sell_quantity: string;
  base_unit: string;
  computed_at: string;
};

export type BbAvailabilityPage = {
  data: BbAvailabilityRow[];
  nextCursor: string | null;
};

const MAX_ATTEMPTS = 3;

function sleep(ms: number) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export async function billingBabaListAvailability(
  config: Env,
  partner: { integrationId: string; secret: string },
  query: {
    cursor?: string;
    limit?: number;
    billingBabaItemIds?: string[];
  },
): Promise<BbAvailabilityPage> {
  const limit = Math.min(Math.max(query.limit ?? 100, 1), 200);
  const params = new URLSearchParams({ limit: String(limit) });
  if (query.cursor) {
    params.set("cursor", query.cursor);
  }
  if (query.billingBabaItemIds?.length) {
    params.set("billing_baba_item_ids", query.billingBabaItemIds.join(","));
  }

  const path = `/integrations/nazdikwala/availability?${params.toString()}`;
  let lastError: unknown;

  for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
    try {
      const response = await bbFetch(config, path, { method: "GET" }, partner);
      const json = (await response.json().catch(() => ({}))) as {
        data?: BbAvailabilityRow[];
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
          json.error?.message ?? "Billing Baba availability request failed",
          response.status >= 500 ? 503 : response.status,
          json.error?.code ?? "BILLING_BABA_AVAILABILITY_ERROR",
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
        "Billing Baba availability unavailable",
        503,
        "BILLING_BABA_UNAVAILABLE",
        true,
      );
}