import { randomUUID } from "node:crypto";

type Challenge = {
  code: string;
  businessId: string;
  authorizationConsumed: boolean;
};

const challenges = new Map<string, Challenge>();
const authorizationCodes = new Map<
  string,
  { challengeId: string; businessId: string; consumed: boolean }
>();

export type MockBbCatalogItem = {
  id: string;
  barcode: string | null;
  sku?: string | null;
  name: string;
  updated_at: string;
  status: string;
  base_unit: string;
  sale_price: string;
  media?: Array<{ id: string; url?: string; storage_key?: string }>;
  is_deleted?: boolean;
};

const catalogItems: MockBbCatalogItem[] = [];
let catalogFailMode: "none" | "timeout" | "503" = "none";
let webhookFailCode: string | null = null;
const recordedWebhooks: Array<{ path: string; body: unknown }> = [];
export const MOCK_BB_ITEMS_PATH = "/items";

export function resetBillingBabaMock() {
  challenges.clear();
  authorizationCodes.clear();
  catalogItems.length = 0;
  catalogFailMode = "none";
  webhookFailCode = null;
  recordedWebhooks.length = 0;
}

export function setBillingBabaWebhookFailCode(code: string | null) {
  webhookFailCode = code;
}

export function getRecordedWebhooks() {
  return [...recordedWebhooks];
}

export function seedBillingBabaCatalogItems(items: MockBbCatalogItem[]) {
  catalogItems.push(...items);
}

export function setBillingBabaCatalogFailMode(mode: typeof catalogFailMode) {
  catalogFailMode = mode;
}

export function seedBillingBabaChallenge(
  challengeId: string,
  code: string,
  businessId = randomUUID(),
) {
  challenges.set(challengeId, {
    code,
    businessId,
    authorizationConsumed: false,
  });
}

export function installBillingBabaFetchMock(
  baseUrl: string,
  apiBaseUrl?: string,
) {
  const normalized = baseUrl.replace(/\/$/, "");
  const apiNormalized = apiBaseUrl?.replace(/\/$/, "");

  return async (input: RequestInfo | URL, init?: RequestInit): Promise<Response> => {
    const url = typeof input === "string" ? input : input.toString();
    const isIntegrations = url.startsWith(normalized);
    const isApi =
      apiNormalized != null &&
      apiNormalized.length > 0 &&
      url.startsWith(apiNormalized);
    if (!isIntegrations && !isApi) {
      throw new Error(`Unexpected fetch URL: ${url}`);
    }

    const path = url.slice(isIntegrations ? normalized.length : apiNormalized!.length);
    const method = (init?.method ?? "GET").toUpperCase();

    if (method === "GET" && path.startsWith(MOCK_BB_ITEMS_PATH)) {
      if (catalogFailMode === "timeout") {
        await new Promise((resolve) => setTimeout(resolve, 35_000));
        return new Response("{}", { status: 504 });
      }
      if (catalogFailMode === "503") {
        return new Response(
          JSON.stringify({
            error: {
              code: "BILLING_BABA_UNAVAILABLE",
              message: "Unavailable",
              retryable: true,
            },
          }),
          { status: 503 },
        );
      }
      const parsed = new URL(path, "http://localhost");
      const limit = Number(parsed.searchParams.get("limit") ?? "100");
      const cursor = parsed.searchParams.get("cursor");
      const active = catalogItems.filter((item) => !item.is_deleted);
      let start = 0;
      if (cursor) {
        const idx = active.findIndex((item) => item.id === cursor);
        start = idx >= 0 ? idx + 1 : 0;
      }
      const slice = active.slice(start, start + limit);
      const nextCursor =
        start + slice.length < active.length
          ? (active[start + slice.length]?.id ?? null)
          : null;
      return new Response(
        JSON.stringify({ data: slice, next_cursor: nextCursor }),
        { status: 200 },
      );
    }

    if (isApi && method === "POST" && path.includes("webhooks/nazdikwala")) {
      const bodyText =
        typeof init?.body === "string" ? init.body : String(init?.body ?? "{}");
      const body = JSON.parse(bodyText) as unknown;
      recordedWebhooks.push({ path, body });
      if (webhookFailCode === "UNIT_NOT_MAPPED") {
        return new Response(
          JSON.stringify({
            error: {
              code: "UNIT_NOT_MAPPED",
              message: "Unit not mapped",
              retryable: false,
            },
          }),
          { status: 422 },
        );
      }
      if (webhookFailCode === "503") {
        return new Response(
          JSON.stringify({
            error: {
              code: "BILLING_BABA_UNAVAILABLE",
              message: "Down",
              retryable: true,
            },
          }),
          { status: 503 },
        );
      }
      return new Response(JSON.stringify({ accepted: true }), { status: 202 });
    }

    if (method !== "POST") {
      return new Response("{}", { status: 404 });
    }

    const bodyText =
      typeof init?.body === "string" ? init.body : String(init?.body ?? "{}");
    const body = JSON.parse(bodyText) as Record<string, string>;

    if (path === "/link/verify") {
      const challenge = challenges.get(body.challenge_id ?? "");
      if (!challenge) {
        return new Response(
          JSON.stringify({
            error: {
              code: "INVALID_LINK_CHALLENGE",
              message: "Invalid or expired challenge",
              retryable: false,
            },
          }),
          { status: 401 },
        );
      }
      if (challenge.code !== body.challenge) {
        return new Response(
          JSON.stringify({
            error: {
              code: "INVALID_LINK_CHALLENGE",
              message: "Invalid challenge code",
              retryable: false,
            },
          }),
          { status: 401 },
        );
      }
      const authorizationCode = randomUUID();
      authorizationCodes.set(authorizationCode, {
        challengeId: body.challenge_id ?? "",
        businessId: challenge.businessId,
        consumed: false,
      });
      return new Response(
        JSON.stringify({
          data: {
            authorization_code: authorizationCode,
            billing_baba_business_id: challenge.businessId,
          },
        }),
        { status: 200 },
      );
    }

    if (path === "/link/exchange" || path.endsWith("/link/exchange")) {
      const auth = authorizationCodes.get(body.authorization_code ?? "");
      if (!auth || auth.consumed) {
        return new Response(
          JSON.stringify({
            error: {
              code: "INVALID_AUTHORIZATION_CODE",
              message: "Authorization code invalid or expired",
              retryable: false,
            },
          }),
          { status: 401 },
        );
      }
      auth.consumed = true;
      const challenge = challenges.get(auth.challengeId);
      if (challenge) {
        challenge.authorizationConsumed = true;
      }
      return new Response(
        JSON.stringify({
          data: {
            status: "CONNECTED",
            integration_id: body.integration_id,
            billing_baba_business_id: auth.businessId,
            outbound_partner_secret: `bb-outbound-${body.integration_id}`,
          },
        }),
        { status: 200 },
      );
    }

    return new Response("{}", { status: 404 });
  };
}
