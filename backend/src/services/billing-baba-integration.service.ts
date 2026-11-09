import { randomBytes, randomUUID } from "node:crypto";

import type { Env } from "../config/env.js";
import { BillingBabaLinkClient } from "../clients/billing-baba-link.client.js";
import type { Repositories } from "../repositories/index.js";
import type { VendorIntegrationRow } from "../repositories/platform.repository.js";
import {
  decryptIntegrationSecret,
  encryptIntegrationSecret,
} from "../utils/integration-credentials.js";
import {
  IntegrationError,
  forbidden,
  integrationError,
  isPgUniqueViolation,
  notFound,
} from "../utils/errors.js";

const PROVIDER = "BILLING_BABA" as const;
const DEFAULT_SETTINGS = { default_marketplace_pricing_source: "BILLING_BABA" };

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

function generateInboundPartnerSecret(): string {
  return randomBytes(32).toString("base64url");
}

function mapAlreadyLinked(error: unknown): never | void {
  if (!(error instanceof IntegrationError)) {
    return;
  }
  if (
    error.statusCode === 409 ||
    error.code === "INTEGRATION_ALREADY_LINKED"
  ) {
    throw integrationError(
      "Billing Baba integration is already linked",
      409,
      "INTEGRATION_ALREADY_LINKED",
    );
  }
}

export class BillingBabaService {
  private onConnected: ((integrationId: string) => void) | null = null;
  private readonly linkClient: BillingBabaLinkClient;

  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {
    this.linkClient = new BillingBabaLinkClient(config);
  }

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
    return {
      ...base,
      integration_id: integration?.integrationId ?? null,
      status: integration?.status ?? "PENDING",
      last_event_at: integration?.lastEventAt?.toISOString() ?? null,
      last_sync_at: integration?.lastSyncAt?.toISOString() ?? null,
      last_error: integration?.lastError ?? null,
      link_health: serializeLinkHealth(integration),
    };
  }

  private idempotencyStorageKey(vendorId: string, idempotencyKey: string) {
    return `bb-link:${vendorId}:${idempotencyKey}`;
  }

  async completeLink(
    userId: string,
    body: {
      link_challenge_id: string;
      challenge_code: string;
      idempotency_key: string;
    },
    headerIdempotencyKey?: string,
  ) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    if (!vendor.ownerUserId || vendor.ownerUserId !== userId) {
      throw forbidden("Only the vendor owner can complete Billing Baba linking");
    }

    const idempotencyKey = headerIdempotencyKey?.trim() || body.idempotency_key;
    const storageKey = this.idempotencyStorageKey(vendor.id, idempotencyKey);
    const existingIdempotency = await this.repos.order.getIdempotency(storageKey);
    if (existingIdempotency?.responseBody) {
      return JSON.parse(existingIdempotency.responseBody) as Record<
        string,
        unknown
      >;
    }

    let integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      PROVIDER,
    );
    if (integration?.status === "CONNECTED") {
      throw integrationError(
        "Billing Baba integration is already linked",
        409,
        "INTEGRATION_ALREADY_LINKED",
      );
    }

    if (!this.config.integrationCredentialsKey) {
      throw integrationError(
        "Integration credentials encryption is not configured",
        503,
        "INTEGRATION_NOT_CONFIGURED",
        false,
      );
    }

    const integrationUuid = integration?.integrationId ?? randomUUID();
    integration = await this.repos.integration.upsert({
      vendorId: vendor.id,
      provider: PROVIDER,
      status: "PENDING",
      integrationId: integrationUuid,
      settings: defaultSettings(integration),
      lastError: null,
      linkHealth: "degraded",
    });

    const inboundPlaintext = generateInboundPartnerSecret();

    try {
      const verify = await this.linkClient.verifyLink(
        body.link_challenge_id,
        body.challenge_code,
      );

      await this.repos.integration.updateById(integration.id, {
        lastBbContactAt: new Date(),
        lastEventAt: new Date(),
        linkHealth: "ok",
        billingBabaBusinessId: verify.billingBabaBusinessId ?? null,
      });

      const exchange = await this.linkClient.exchangeCredentials({
        authorizationCode: verify.authorizationCode,
        integrationId: integrationUuid,
        nazdikwalaVendorId: vendor.id,
        inboundPartnerSecret: inboundPlaintext,
        idempotencyKey,
      });

      if (exchange.status !== "CONNECTED") {
        throw integrationError(
          "Billing Baba did not confirm connection",
          503,
          "BILLING_BABA_LINK_INCOMPLETE",
          true,
        );
      }

      const resolvedIntegrationId = exchange.integrationId || integrationUuid;
      const outboundCiphertext = encryptIntegrationSecret(
        exchange.outboundPartnerSecret,
        this.config.integrationCredentialsKey,
        { aad: resolvedIntegrationId },
      );
      const inboundCiphertext = encryptIntegrationSecret(
        inboundPlaintext,
        this.config.integrationCredentialsKey,
        { aad: resolvedIntegrationId },
      );

      const linkedAt = new Date();
      const businessId =
        exchange.billingBabaBusinessId ?? verify.billingBabaBusinessId ?? null;

      const updated = await this.repos.integration.updateById(integration.id, {
        status: "CONNECTED",
        integrationId: resolvedIntegrationId,
        billingBabaBusinessId: businessId,
        externalStoreId: businessId ? String(businessId) : integration.externalStoreId,
        outboundPartnerSecretCiphertext: outboundCiphertext,
        inboundPartnerSecretCiphertext: inboundCiphertext,
        linkedAt,
        lastBbContactAt: linkedAt,
        lastEventAt: linkedAt,
        lastError: null,
        linkHealth: "ok",
        settings: defaultSettings(integration),
      });

      const response = {
        schema_version: 1,
        integration_id: updated?.integrationId ?? resolvedIntegrationId,
        status: "CONNECTED" as const,
        billing_baba_business_id: businessId,
        partner_credentials_issued: true,
      };

      await this.repos.order.saveIdempotency(
        storageKey,
        userId,
        "billing_baba_link",
        vendor.id,
        JSON.stringify(response),
      );

      const connectedIntegrationId =
        updated?.integrationId ?? resolvedIntegrationId;
      if (connectedIntegrationId && this.onConnected) {
        this.onConnected(connectedIntegrationId);
      }

      return response;
    } catch (error) {
      mapAlreadyLinked(error);

      const message =
        error instanceof IntegrationError
          ? error.message
          : error instanceof Error
            ? error.message
            : "Billing Baba link failed";
      const health =
        error instanceof IntegrationError && error.retryable
          ? "degraded"
          : "error";
      await this.repos.integration.updateById(integration.id, {
        status: "ERROR",
        lastError: message,
        linkHealth: health,
        lastEventAt: new Date(),
      });

      if (isPgUniqueViolation(error)) {
        throw integrationError(
          "This Billing Baba business is already linked to another vendor",
          409,
          "INTEGRATION_ALREADY_LINKED",
        );
      }
      if (error instanceof IntegrationError) {
        throw error;
      }
      throw integrationError(message, 503, "BILLING_BABA_LINK_FAILED", true);
    }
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
    return this.decryptOutboundPartnerSecret(row);
  }
}
