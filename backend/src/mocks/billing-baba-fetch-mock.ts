import { randomUUID } from "node:crypto";

type Challenge = {
  code: string;
  businessId: string;
  authorizationConsumed: boolean;
};

const challenges = new Map<string, Challenge>();
/** Stable BB integration_id per business for re-link tests and idempotent authorize. */
const businessIntegrationIds = new Map<string, string>();
const authorizationCodes = new Map<
  string,
  { challengeId: string; businessId: string; consumed: boolean }
>();
const completeIdempotencySeen = new Set<string>();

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
let partnerPingHttpStatus = 200;
const recordedWebhooks: Array<{ path: string; body: unknown }> = [];
const recordedPlatformPosts: string[] = [];
export const MOCK_BB_ITEMS_PATH =
  "/integrations/nazdikwala/catalog/items";

export function resetBillingBabaMock() {
  challenges.clear();
  businessIntegrationIds.clear();
  authorizationCodes.clear();
  completeIdempotencySeen.clear();
  catalogItems.length = 0;
  catalogFailMode = "none";
  webhookFailCode = null;
  partnerPingHttpStatus = 200;
  recordedWebhooks.length = 0;
  recordedPlatformPosts.length = 0;
}

export function getRecordedPlatformPosts() {
  return [...recordedPlatformPosts];
}

export function setBillingBabaWebhookFailCode(code: string | null) {
  webhookFailCode = code;
}

export function setBillingBabaPartnerPingHttpStatus(status: number) {
  partnerPingHttpStatus = status;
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

export function installBillingBabaFetchMock(apiBaseUrl: string) {
  const apiNormalized = apiBaseUrl.replace(/\/$/, "");

  return async (input: RequestInfo | URL, init?: RequestInit): Promise<Response> => {
    const url = typeof input === "string" ? input : input.toString();
    if (!url.startsWith(apiNormalized)) {
      throw new Error(`Unexpected fetch URL: ${url}`);
    }

    const path = url.slice(apiNormalized.length);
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

    if (method === "POST" && path.includes("webhooks/nazdikwala")) {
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
      if (webhookFailCode === "404") {
        return new Response(
          JSON.stringify({
            error: {
              code: "NOT_FOUND",
              message: "Webhook route not implemented yet",
              retryable: false,
            },
          }),
          { status: 404 },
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

    const linkChallengeId = body.link_challenge_id ?? body.challenge_id ?? "";
    const challengeCode = body.challenge_code ?? body.challenge ?? "";

    function challengeFailure(code: string, message: string, status = 401) {
      return new Response(
        JSON.stringify({
          error: { code, message, retryable: false },
        }),
        { status },
      );
    }

    if (
      path === "/integrations/nazdikwala/link/preview" ||
      path.endsWith("/integrations/nazdikwala/link/preview")
    ) {
      const challenge = challenges.get(linkChallengeId);
      if (!challenge) {
        return challengeFailure("CHALLENGE_EXPIRED", "Challenge expired");
      }
      if (challengeCode && challenge.code !== challengeCode) {
        return challengeFailure("CHALLENGE_INVALID", "Invalid challenge code");
      }
      const expiresAt = new Date(Date.now() + 15 * 60 * 1000).toISOString();
      return new Response(
        JSON.stringify({
          data: {
            schema_version: 1,
            link_challenge_id: linkChallengeId,
            billing_baba_business_id: challenge.businessId,
            business_display_name: "Mock BB Business",
            expires_at: expiresAt,
          },
        }),
        { status: 200 },
      );
    }

    if (
      path === "/integrations/nazdikwala/link/authorize" ||
      path.endsWith("/integrations/nazdikwala/link/authorize")
    ) {
      const challenge = challenges.get(linkChallengeId);
      if (!challenge) {
        return challengeFailure("CHALLENGE_EXPIRED", "Challenge expired");
      }
      if (challenge.code !== challengeCode) {
        return challengeFailure("CHALLENGE_INVALID", "Invalid challenge code");
      }
      const authorizationCode = randomUUID();
      let integrationId = businessIntegrationIds.get(challenge.businessId);
      if (!integrationId) {
        integrationId = randomUUID();
        businessIntegrationIds.set(challenge.businessId, integrationId);
      }
      authorizationCodes.set(authorizationCode, {
        challengeId: linkChallengeId,
        businessId: challenge.businessId,
        consumed: false,
      });
      return new Response(
        JSON.stringify({
          data: {
            schema_version: 1,
            authorization_code: authorizationCode,
            integration_id: integrationId,
            billing_baba_business_id: challenge.businessId,
            expires_at: new Date(Date.now() + 120_000).toISOString(),
          },
        }),
        { status: 200 },
      );
    }

    if (
      path.includes("/integrations/nazdikwala/platform/disconnect") ||
      path.includes("/integrations/nazdikwala/platform/linked-business-display") ||
      path.includes("/integrations/nazdikwala/platform/refresh-vendor-display")
    ) {
      recordedPlatformPosts.push(path);
      return new Response(
        JSON.stringify({
          data: {
            ok: true,
            status: "DISCONNECTED",
            business_display_name: "Mock BB Business",
          },
        }),
        { status: 200 },
      );
    }

    if (
      path === "/integrations/nazdikwala/partner/ping" ||
      path.endsWith("/integrations/nazdikwala/partner/ping")
    ) {
      if (partnerPingHttpStatus !== 200) {
        return new Response(
          JSON.stringify({
            error: { code: "MOCK_PEER_PING", message: "mock partner ping failure" },
          }),
          { status: partnerPingHttpStatus },
        );
      }
      return new Response(JSON.stringify({ data: { ok: true } }), {
        status: 200,
      });
    }

    if (
      path === "/integrations/nazdikwala/link/complete" ||
      path.endsWith("/integrations/nazdikwala/link/complete")
    ) {
      const auth = authorizationCodes.get(body.authorization_code ?? "");
      if (!auth) {
        return challengeFailure(
          "AUTHORIZATION_CODE_INVALID",
          "Invalid authorization code",
        );
      }
      const idempotencyKey = body.idempotency_key ?? "";
      const replay = completeIdempotencySeen.has(idempotencyKey);
      if (auth.consumed && !replay) {
        return challengeFailure(
          "AUTHORIZATION_CODE_INVALID",
          "Authorization code already used",
        );
      }
      if (!replay) {
        auth.consumed = true;
        completeIdempotencySeen.add(idempotencyKey);
      }
      const integrationId = body.integration_id ?? randomUUID();
      const data: Record<string, unknown> = {
        schema_version: 1,
        integration_id: integrationId,
        status: "CONNECTED",
        billing_baba_business_id: auth.businessId,
        partner_credentials_issued: true,
      };
      if (!replay) {
        data.partner_secret = `bb-outbound-${integrationId}`;
      }
      return new Response(JSON.stringify({ data }), { status: 200 });
    }

    return new Response("{}", { status: 404 });
  };
}
