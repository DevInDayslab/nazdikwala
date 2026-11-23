import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { VendorIntegrationRow } from "../repositories/platform.repository.js";
import { decryptIntegrationSecret } from "../utils/integration-credentials.js";
import { decryptPartnerSecret as decryptStoredPartnerSecret } from "../integrations/integration-partner-crypto.js";
import { integrationError, notFound } from "../utils/errors.js";

const PROVIDER = "BILLING_BABA" as const;
const DEFAULT_SETTINGS = {
  default_marketplace_pricing_source: "BILLING_BABA",
  auto_mark_out_of_stock_when_zero: false,
};

function defaultSettings(
  row: VendorIntegrationRow | null | undefined,
): Record<string, unknown> {
  const stored = row?.settings;
  if (stored && typeof stored === "object" && !Array.isArray(stored)) {
    return {
      ...DEFAULT_SETTINGS,
      ...(stored as Record<string, unknown>),
    };
  }
  return { ...DEFAULT_SETTINGS };
}

function serializeLinkHealth(row: VendorIntegrationRow | null) {
  return row?.linkHealth ?? "error";
}

function integrationStatusDto(row: VendorIntegrationRow | null) {
  const connected = row?.status === "CONNECTED";
  const externalStoreId =
    row?.externalStoreId ??
    (row?.billingBabaBusinessId ? String(row.billingBabaBusinessId) : null);
  return {
    schema_version: 1 as const,
    connected,
    status: row?.status ?? "PENDING",
    integration_id: row?.integrationId ?? null,
    external_store_id: externalStoreId,
    last_sync_at: row?.lastSyncAt?.toISOString() ?? null,
    last_error: row?.lastError ?? null,
    settings: defaultSettings(row),
    externalStoreId,
    lastSyncAt: row?.lastSyncAt?.toISOString() ?? null,
    lastError: row?.lastError ?? null,
    id: row?.id,
    provider: PROVIDER,
  };
}

export class BillingBabaService {
  private onConnected: ((integrationId: string) => void) | null = null;

  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  setOnConnected(handler: (integrationId: string) => void) {
    this.onConnected = handler;
  }

  async connect(
    userId: string,
    input: { schemaVersion: number; externalStoreId?: string },
  ) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }

    const existing = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      PROVIDER,
    );
    if (existing?.status === "CONNECTED") {
      throw integrationError(
        "Billing Baba integration is already linked",
        409,
        "INTEGRATION_ALREADY_LINKED",
      );
    }

    const integration = await this.repos.integration.upsert({
      vendorId: vendor.id,
      provider: PROVIDER,
      status: "PENDING",
      externalStoreId: input.externalStoreId ?? existing?.externalStoreId,
      integrationId: existing?.integrationId ?? undefined,
      settings: defaultSettings(existing),
      lastError: null,
      linkHealth: existing?.linkHealth ?? "ok",
    });

    return {
      schema_version: 1,
      id: integration.id,
      provider: integration.provider,
      status: integration.status,
      external_store_id: integration.externalStoreId,
      integration_id: integration.integrationId,
      message:
        "Use POST /v1/vendors/me/integrations/billing-baba/link/complete with your Billing Baba link code to finish connection.",
      externalStoreId: integration.externalStoreId,
    };
  }

  async getStatus(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      PROVIDER,
    );
    if (!integration) {
      return {
        schema_version: 1,
        connected: false,
        status: "PENDING",
        integration_id: null,
        external_store_id: null,
        last_sync_at: null,
        last_error: null,
        settings: { ...DEFAULT_SETTINGS },
        externalStoreId: null,
        lastSyncAt: null,
        lastError: null,
      };
    }
    return integrationStatusDto(integration);
  }

  async getLinkStatus(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      PROVIDER,
    );
    const base = integrationStatusDto(integration);
    const outboxPeerNotReady =
      integration?.integrationId && integration.status === "CONNECTED"
        ? await this.repos.integrationOps.countPeerNotReadyOutbound(
            integration.integrationId,
          )
        : 0;
    return {
      ...base,
      integration_id: integration?.integrationId ?? null,
      status: integration?.status ?? "PENDING",
      last_event_at: integration?.lastEventAt?.toISOString() ?? null,
      last_sync_at: integration?.lastSyncAt?.toISOString() ?? null,
      last_error: integration?.lastError ?? null,
      link_health: serializeLinkHealth(integration),
      outbox_peer_not_ready_count: outboxPeerNotReady,
      vendor_rotate_enabled: this.config.billingBabaVendorRotateEnabled,
    };
  }

  private async decryptCredential(
    ciphertext: string | null,
    integrationId: string | null,
  ): Promise<string | null> {
    if (!ciphertext || !this.config.integrationCredentialsKey) {
      return null;
    }
    try {
      return decryptIntegrationSecret(
        ciphertext,
        this.config.integrationCredentialsKey,
        integrationId ? { aad: integrationId } : undefined,
      );
    } catch {
      return null;
    }
  }

  async decryptOutboundPartnerSecret(
    row: VendorIntegrationRow,
  ): Promise<string | null> {
    return this.decryptCredential(
      row.outboundPartnerSecretCiphertext,
      row.integrationId,
    );
  }

  async decryptInboundPartnerSecret(
    row: VendorIntegrationRow,
  ): Promise<string | null> {
    return this.decryptCredential(
      row.inboundPartnerSecretCiphertext,
      row.integrationId,
    );
  }

  /** Outbound secret for signed calls to Billing Baba. */
  async decryptPartnerSecret(row: VendorIntegrationRow): Promise<string | null> {
    const fromColumn = await this.decryptOutboundPartnerSecret(row);
    if (fromColumn) {
      return fromColumn;
    }
    if (!row.integrationId) {
      return null;
    }
    const integration = this.config.integration;
    if (!integration) {
      return null;
    }
    const ciphertexts =
      await this.repos.integration.listActivePartnerCredentialCiphertexts(
        row.integrationId,
      );
    for (const ciphertext of ciphertexts) {
      try {
        const secret = decryptStoredPartnerSecret(integration, ciphertext);
        if (secret.trim().length > 0) {
          return secret;
        }
      } catch {
        continue;
      }
    }
    return null;
  }
}
