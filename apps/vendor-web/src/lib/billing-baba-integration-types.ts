import { getApiErrorMessage } from "@/lib/api-client";

export type BillingBabaLinkPreview = {
  linkChallengeId: string;
  challengeCode: string;
  businessDisplayName: string;
  billingBabaBusinessId: string;
  expiresAt: string;
};

export type BillingBabaIntegrationStatus = {
  connected: boolean;
  status?: string;
  integrationId?: string;
  externalStoreId?: string;
  billingBabaBusinessId?: string;
  billingBabaBusinessName?: string;
  billingBabaBusinessLogoUrl?: string;
  linkedAt?: string;
  lastSyncAt?: string;
  lastError?: string;
  linkHealth?: string;
  syncStatusMessage?: string;
  settings?: Record<string, unknown>;
  vendorRotateEnabled?: boolean;
};

export type BillingBabaCredentialsRotateResult = {
  integrationId: string;
  graceExpiresAt: string;
  partnerSecret?: string;
};

function businessNameFromSettings(
  settings: Record<string, unknown> | undefined,
): string | undefined {
  if (!settings) return undefined;
  const raw = settings.billing_baba_business_display_name;
  if (typeof raw === "string" && raw.trim()) return raw.trim();
  return undefined;
}

function businessLogoFromSettings(
  settings: Record<string, unknown> | undefined,
): string | undefined {
  if (!settings) return undefined;
  const raw = settings.billing_baba_business_logo_url;
  if (typeof raw === "string" && raw.trim()) return raw.trim();
  return undefined;
}

function normalizePayload(body: unknown): Record<string, unknown> {
  if (body && typeof body === "object" && "data" in body) {
    const data = (body as { data: unknown }).data;
    if (data && typeof data === "object") {
      return data as Record<string, unknown>;
    }
  }
  return (body ?? {}) as Record<string, unknown>;
}

export function parseLinkPreview(body: unknown): BillingBabaLinkPreview {
  const json = normalizePayload(body);
  const code = (json.challenge_code as string | undefined) ?? "";
  return {
    linkChallengeId: String(json.link_challenge_id ?? ""),
    challengeCode: code,
    businessDisplayName:
      (json.business_display_name as string | undefined) ??
      "Billing Baba business",
    billingBabaBusinessId: String(json.billing_baba_business_id ?? ""),
    expiresAt: String(json.expires_at ?? ""),
  };
}

export function parseIntegrationStatus(
  body: unknown,
): BillingBabaIntegrationStatus {
  const json = normalizePayload(body);
  const settings = json.settings as Record<string, unknown> | undefined;
  return {
    connected: json.connected === true,
    status: json.status as string | undefined,
    integrationId: json.integration_id as string | undefined,
    externalStoreId:
      (json.external_store_id as string | undefined) ??
      (json.externalStoreId as string | undefined),
    billingBabaBusinessId: json.billing_baba_business_id as string | undefined,
    billingBabaBusinessName:
      (json.billing_baba_business_name as string | undefined) ??
      businessNameFromSettings(settings),
    billingBabaBusinessLogoUrl:
      (json.billing_baba_business_logo_url as string | undefined) ??
      businessLogoFromSettings(settings),
    linkedAt: json.linked_at as string | undefined,
    lastSyncAt:
      (json.last_sync_at as string | undefined) ??
      (json.lastSyncAt as string | undefined),
    lastError:
      (json.last_error as string | undefined) ??
      (json.lastError as string | undefined),
    linkHealth: json.link_health as string | undefined,
    syncStatusMessage: json.sync_status_message as string | undefined,
    settings,
    vendorRotateEnabled: json.vendor_rotate_enabled === true,
  };
}

export function billingBabaPartnerPingErrorMessage(error: unknown): string {
  if (typeof error === "object" && error !== null && "code" in error) {
    const code = (error as { code?: string }).code;
    if (code === "BILLING_BABA_PEER_UNREACHABLE") {
      return "Billing Baba is unreachable. Check your connection and try again.";
    }
    if (code === "BILLING_BABA_PEER_NOT_READY") {
      return "Billing Baba integration is not ready yet (endpoint missing).";
    }
    if (code === "BILLING_BABA_PEER_CREDENTIALS_REJECTED") {
      return "Billing Baba rejected the connection credentials.";
    }
  }
  return getApiErrorMessage(error);
}

export function displayBusinessName(
  status: BillingBabaIntegrationStatus,
): string | undefined {
  const name = status.billingBabaBusinessName?.trim();
  if (name) return name;
  return undefined;
}

export function displaySyncStatus(status: BillingBabaIntegrationStatus): string {
  const message = status.syncStatusMessage?.trim();
  if (message) {
    if (message.toLowerCase() === "linked") return "In sync";
    return message;
  }
  if (status.linkHealth === "ok") return "In sync";
  if (status.linkHealth === "degraded") return "Needs attention";
  return "Unknown";
}
