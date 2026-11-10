import { randomUUID } from "node:crypto";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import type { IntegrationConfig } from "../config/integration.config.js";
import * as schema from "../db/schema/index.js";
import { vendorIntegrations } from "../db/schema/platform.js";
import { recordIntegrationAudit } from "./integration-audit.service.js";
import {
  findIdempotentResponse,
  hashRequestBody,
  storeIdempotentResponse,
} from "./integration-idempotency.service.js";
import {
  decryptPartnerSecret,
  encryptPartnerSecret,
  generatePartnerSecret,
} from "./integration-partner-crypto.js";
import { IntegrationErrors } from "./integration-app-error.js";
import { assertTransition } from "./integration-state-machine.js";
import { BillingBabaApiClient } from "./billing-baba-api-client.js";
import { BillingBabaIntegrationRepository } from "./billing-baba-integration.repository.js";
import { assertVendorLinkPreviewRateLimits } from "./integration-preview-rate-limit.js";
import { encryptIntegrationSecret } from "../utils/integration-credentials.js";

type Db = PostgresJsDatabase<typeof schema>;

const NW_LINK_SCOPE = "nw_link_complete";

type LinkResumeConfig = {
  integration_id?: string;
  authorization_code?: string;
  billing_baba_business_id?: string;
};

export class BillingBabaIntegrationService {
  private readonly repo: BillingBabaIntegrationRepository;
  private readonly bbClient: BillingBabaApiClient;
  private onConnected: ((integrationId: string) => void) | null = null;

  constructor(
    private readonly db: Db,
    private readonly integration: IntegrationConfig,
    databaseUrl: string,
    private readonly integrationCredentialsKey?: string,
  ) {
    this.repo = new BillingBabaIntegrationRepository(db);
    this.bbClient = new BillingBabaApiClient(
      integration,
      databaseUrl,
      integration.billingBabaApiBaseUrl,
    );
  }

  setOnConnected(handler: (integrationId: string) => void) {
    this.onConnected = handler;
  }

  async getStatus(vendorId: string) {
    const row = await this.repo.findVendorIntegration(vendorId);
    const settings =
      (row?.settings as { default_marketplace_pricing_source?: string }) ?? {};
    if (!row) {
      return {
        schema_version: 1,
        connected: false,
        status: "PENDING",
        external_store_id: null,
        integration_id: null,
        billing_baba_business_id: null,
        last_sync_at: null,
        last_error: null,
        settings: {
          default_marketplace_pricing_source:
            settings.default_marketplace_pricing_source ?? "BILLING_BABA",
        },
        link_health: "error",
      };
    }
    return {
      schema_version: 1,
      connected: row.status === "CONNECTED",
      status: row.status,
      external_store_id: row.externalStoreId,
      integration_id: row.integrationId,
      billing_baba_business_id: row.billingBabaBusinessId,
      last_sync_at: row.lastSyncAt?.toISOString() ?? null,
      last_error: row.lastError,
      settings: {
        default_marketplace_pricing_source:
          (row.settings as { default_marketplace_pricing_source?: string })
            ?.default_marketplace_pricing_source ?? "BILLING_BABA",
      },
      link_health:
        row.status === "CONNECTED"
          ? "ok"
          : row.lastError
            ? "error"
            : "degraded",
    };
  }

  async linkPreview(
    vendorId: string,
    _userId: string,
    body: {
      linkChallengeId?: string;
      challengeCode?: string;
    },
    clientIp = "unknown",
  ) {
    assertVendorLinkPreviewRateLimits(
      this.integration,
      vendorId,
      clientIp,
    );

    const preview = await this.bbClient.linkPreview({
      schema_version: 1,
      link_challenge_id: body.linkChallengeId,
      challenge_code: body.challengeCode,
    });

    return {
      schema_version: 1,
      link_challenge_id: preview.link_challenge_id,
      billing_baba_business_id: preview.billing_baba_business_id,
      business_display_name: preview.business_display_name,
      expires_at: preview.expires_at,
    };
  }

  async linkComplete(input: {
    vendorId: string;
    userId: string;
    linkChallengeId: string;
    challengeCode: string;
    idempotencyKey: string;
    correlationId?: string;
  }): Promise<Record<string, unknown>> {
    const requestHash = hashRequestBody({
      link_challenge_id: input.linkChallengeId,
      challenge_code: input.challengeCode,
      vendor_id: input.vendorId,
    });

    const cached = await findIdempotentResponse<Record<string, unknown>>(
      this.db,
      NW_LINK_SCOPE,
      input.idempotencyKey,
      requestHash,
    );
    if (cached) {
      return cached;
    }

    await this.db.transaction(async (tx) => {
      const txRepo = new BillingBabaIntegrationRepository(tx);
      let row = await txRepo.lockVendorIntegrationRow(input.vendorId);
      if (!row) {
        row = await txRepo.ensurePendingRow(input.vendorId);
      }
      if (row.status === "CONNECTED" && row.integrationId) {
        throw IntegrationErrors.alreadyConnected();
      }
      const linkSettings = (row.settings ?? {}) as Record<string, unknown>;
      if (
        linkSettings.linkCompletionInFlight &&
        linkSettings.linkCompletionInFlight !== input.idempotencyKey
      ) {
        throw IntegrationErrors.inProgress();
      }
      await txRepo.updateIntegration(row.id, {
        settings: {
          ...linkSettings,
          linkCompletionInFlight: input.idempotencyKey,
        },
      });
    });

    let authorizationCode: string | undefined;
    let integrationId: string | undefined;
    let billingBabaBusinessId: string | undefined;

  const rowBeforeAuthorize = await this.repo.findVendorIntegration(
      input.vendorId,
    );
    const settingsBefore =
      (rowBeforeAuthorize?.settings as Record<string, unknown>) ?? {};
    const stepKeys =
      (settingsBefore.linkStepKeys as {
        authorize?: string;
        complete?: string;
      }) ?? {};
    let authorizeIdempotencyKey = stepKeys.authorize;
    if (!authorizeIdempotencyKey) {
      authorizeIdempotencyKey = randomUUID();
      if (rowBeforeAuthorize) {
        await this.repo.updateIntegration(rowBeforeAuthorize.id, {
          settings: {
            ...settingsBefore,
            linkStepKeys: {
              ...stepKeys,
              authorize: authorizeIdempotencyKey,
              complete: input.idempotencyKey,
            },
          },
        });
      }
    }

    try {
      const authorize = await this.bbClient.linkAuthorize({
        schema_version: 1,
        link_challenge_id: input.linkChallengeId,
        challenge_code: input.challengeCode,
        nazdikwala_vendor_id: input.vendorId,
        idempotency_key: authorizeIdempotencyKey,
      });

      authorizationCode = authorize.authorization_code;
      integrationId = authorize.integration_id;
      billingBabaBusinessId = authorize.billing_baba_business_id;

      await this.db.transaction(async (tx) => {
        const txRepo = new BillingBabaIntegrationRepository(tx);
        const row = await txRepo.lockVendorIntegrationRow(input.vendorId);
        if (!row) {
          throw IntegrationErrors.integrationNotFound();
        }
        const resume: LinkResumeConfig = {
          integration_id: integrationId,
          authorization_code: authorizationCode,
          billing_baba_business_id: billingBabaBusinessId,
        };
        await txRepo.updateIntegration(row.id, {
          integrationId,
          billingBabaBusinessId,
          status: "PENDING",
          lastError: null,
          settings: {
            ...(row.settings as Record<string, unknown>),
            linkResume: resume,
            linkCompletionInFlight: input.idempotencyKey,
          },
        });
      });

      const complete = await this.bbClient.linkComplete({
        schema_version: 1,
        authorization_code: authorizationCode,
        nazdikwala_vendor_id: input.vendorId,
        integration_id: integrationId,
        idempotency_key: input.idempotencyKey,
      });

      let partnerSecret = complete.partner_secret;
      if (!partnerSecret) {
        const creds = await this.repo.listVerifiableCredentials(
          integrationId,
          new Date(),
        );
        if (creds.length === 0) {
          await this.markLinkPersistFailure(input, integrationId, complete);
          throw IntegrationErrors.peerError(
            "Billing Baba link completed but partner credentials are not recoverable on retry. Re-initiate link from Billing Baba.",
            409,
            false,
          );
        }
        partnerSecret = undefined;
      }

      const response = await this.persistLinkSuccess({
        vendorId: input.vendorId,
        userId: input.userId,
        integrationId,
        billingBabaBusinessId: complete.billing_baba_business_id,
        partnerSecret,
        idempotencyKey: input.idempotencyKey,
        requestHash,
        correlationId: input.correlationId,
      });

      return response;
    } catch (error) {
      await this.clearInFlight(input.vendorId, input.idempotencyKey);
      const row = await this.repo.findVendorIntegration(input.vendorId);
      if (row) {
        const message =
          error instanceof Error ? error.message : "Link completion failed";
        await this.repo.updateIntegration(row.id, {
          status: row.status === "CONNECTED" ? "CONNECTED" : "ERROR",
          lastError: message,
        });
        await recordIntegrationAudit(this.db, {
          vendorId: input.vendorId,
          integrationId: row.integrationId,
          eventType: "integration.link.complete_failed",
          actor: "user_jwt",
          accountId: input.userId,
          correlationId: input.correlationId,
          metadata: { message },
        });
      }
      throw error;
    }
  }

  private async persistLinkSuccess(input: {
    vendorId: string;
    userId: string;
    integrationId: string;
    billingBabaBusinessId: string;
    partnerSecret?: string;
    idempotencyKey: string;
    requestHash: string;
    correlationId?: string;
  }) {
    const publicResponse = {
      schema_version: 1,
      integration_id: input.integrationId,
      status: "CONNECTED",
      billing_baba_business_id: input.billingBabaBusinessId,
      partner_credentials_issued: true,
    };

    await this.db.transaction(async (tx) => {
      const txRepo = new BillingBabaIntegrationRepository(tx);
      const row = await txRepo.lockVendorIntegrationRow(input.vendorId);
      if (!row?.integrationId) {
        throw IntegrationErrors.integrationNotFound();
      }

      if (input.partnerSecret) {
        await txRepo.revokeAllCredentials(row.integrationId);
        const ciphertext = encryptPartnerSecret(
          this.integration,
          input.partnerSecret,
        );
        await txRepo.insertPartnerCredential({
          integrationId: row.integrationId,
          secretCiphertext: ciphertext,
          keyVersion: Math.floor(Date.now() / 1000),
          status: "active",
        });
      }

      assertTransition(
        (row.status as "PENDING" | "CONNECTED" | "DISCONNECTED" | "ERROR") ??
          "PENDING",
        "CONNECTED",
      );

      const linkSettings = (row.settings ?? {}) as Record<string, unknown>;
      delete linkSettings.linkResume;
      delete linkSettings.linkCompletionInFlight;

      const integrationPatch: Partial<typeof vendorIntegrations.$inferInsert> = {
        status: "CONNECTED",
        integrationId: input.integrationId,
        billingBabaBusinessId: input.billingBabaBusinessId,
        externalStoreId: input.billingBabaBusinessId,
        lastError: null,
        settings: linkSettings,
        linkedAt: new Date(),
      };
      if (
        input.partnerSecret &&
        this.integrationCredentialsKey &&
        input.integrationId
      ) {
        integrationPatch.outboundPartnerSecretCiphertext = encryptIntegrationSecret(
          input.partnerSecret,
          this.integrationCredentialsKey,
          { aad: input.integrationId },
        );
      }
      // ASSUMPTION: not confirmed by Ishu — NW-issued inbound secret for BB→NW until BB publishes exchange.
      if (
        this.integrationCredentialsKey &&
        input.integrationId &&
        !row.inboundPartnerSecretCiphertext
      ) {
        integrationPatch.inboundPartnerSecretCiphertext =
          encryptIntegrationSecret(
            generatePartnerSecret(),
            this.integrationCredentialsKey,
            { aad: input.integrationId },
          );
      }
      await txRepo.updateIntegration(row.id, integrationPatch);
    });

    await storeIdempotentResponse(this.db, {
      scope: NW_LINK_SCOPE,
      idempotencyKey: input.idempotencyKey,
      requestHash: input.requestHash,
      response: publicResponse,
      vendorId: input.vendorId,
      integrationId: input.integrationId,
    });

    await recordIntegrationAudit(this.db, {
      integrationId: input.integrationId,
      vendorId: input.vendorId,
      eventType: "integration.link.completed",
      actor: "user_jwt",
      accountId: input.userId,
      correlationId: input.correlationId,
    });

    await this.clearInFlight(input.vendorId, input.idempotencyKey);

    if (this.onConnected) {
      this.onConnected(input.integrationId);
    }

    return publicResponse;
  }

  private async markLinkPersistFailure(
    input: {
      vendorId: string;
      userId: string;
      correlationId?: string;
    },
    integrationId: string,
    complete: { billing_baba_business_id: string },
  ) {
    const row = await this.repo.findVendorIntegration(input.vendorId);
    if (!row) {
      return;
    }
    await this.repo.updateIntegration(row.id, {
      status: "ERROR",
      integrationId,
      billingBabaBusinessId: complete.billing_baba_business_id,
      lastError:
        "Billing Baba reported CONNECTED but Nazdikwala has no partner credentials. Retry with the same idempotency key or re-link from Billing Baba.",
    });
    await recordIntegrationAudit(this.db, {
      vendorId: input.vendorId,
      integrationId,
      eventType: "integration.link.complete_failed_persist",
      actor: "system",
      accountId: input.userId,
      correlationId: input.correlationId,
    });
  }

  private async clearInFlight(vendorId: string, idempotencyKey: string) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row) {
      return;
    }
    const linkSettings = (row.settings ?? {}) as Record<string, unknown>;
    if (linkSettings.linkCompletionInFlight === idempotencyKey) {
      delete linkSettings.linkCompletionInFlight;
      await this.repo.updateIntegration(row.id, { settings: linkSettings });
    }
  }

  async disconnect(vendorId: string, userId: string) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row || row.status !== "CONNECTED" || !row.integrationId) {
      throw IntegrationErrors.invalidState("Integration is not connected");
    }

    const integrationId = row.integrationId!;
    await this.db.transaction(async (tx) => {
      const txRepo = new BillingBabaIntegrationRepository(tx);
      await txRepo.revokeAllCredentials(integrationId);
      await recordIntegrationAudit(tx, {
        integrationId,
        vendorId,
        eventType: "integration.disconnected",
        actor: "user_jwt",
        accountId: userId,
      });
      await txRepo.detachIntegrationReferences(integrationId);
      assertTransition("CONNECTED", "DISCONNECTED");
      await txRepo.updateIntegration(row.id, {
        status: "DISCONNECTED",
        integrationId: null,
        billingBabaBusinessId: null,
        lastError: null,
        settings: {},
      });
    });

    return {
      schema_version: 1,
      integration_id: integrationId,
      status: "DISCONNECTED",
    };
  }

  async rotateCredentials(vendorId: string, userId: string, idempotencyKey: string) {
    const scope = "nw_credentials_rotate";
    const requestHash = hashRequestBody({ vendor_id: vendorId });
    const cached = await findIdempotentResponse<Record<string, unknown>>(
      this.db,
      scope,
      idempotencyKey,
      requestHash,
    );
    if (cached) {
      return cached;
    }

    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row?.integrationId || row.status !== "CONNECTED") {
      throw IntegrationErrors.invalidState(
        "Integration must be connected to rotate credentials",
      );
    }

    const partnerSecret = generatePartnerSecret();
    const ciphertext = encryptPartnerSecret(this.integration, partnerSecret);
    const graceExpiresAt = new Date(
      Date.now() +
        this.integration.operational.credentialRotationGraceHours * 3_600_000,
    );

    await this.db.transaction(async (tx) => {
      const txRepo = new BillingBabaIntegrationRepository(tx);
      const newCred = await txRepo.insertPartnerCredential({
        integrationId: row.integrationId!,
        secretCiphertext: ciphertext,
        keyVersion: Math.floor(Date.now() / 1000),
        status: "active",
      });
      await txRepo.markOtherCredentialsRotating(
        row.integrationId!,
        newCred.id,
        graceExpiresAt,
      );
    });

    const response = {
      schema_version: 1,
      integration_id: row.integrationId,
      partner_secret: partnerSecret,
      grace_expires_at: graceExpiresAt.toISOString(),
    };

    await storeIdempotentResponse(this.db, {
      scope,
      idempotencyKey,
      requestHash,
      response: {
        schema_version: 1,
        integration_id: row.integrationId,
        grace_expires_at: graceExpiresAt.toISOString(),
      },
      vendorId,
      integrationId: row.integrationId,
    });

    await recordIntegrationAudit(this.db, {
      integrationId: row.integrationId,
      vendorId,
      eventType: "integration.credentials.rotated",
      actor: "user_jwt",
      accountId: userId,
    });

    return response;
  }

  async reconnect(
    vendorId: string,
    userId: string,
    idempotencyKey: string,
  ) {
    const scope = "nw_reconnect";
    const requestHash = hashRequestBody({ vendor_id: vendorId });
    const cached = await findIdempotentResponse<Record<string, unknown>>(
      this.db,
      scope,
      idempotencyKey,
      requestHash,
    );
    if (cached) {
      return cached;
    }

    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row?.integrationId) {
      throw IntegrationErrors.integrationNotFound();
    }
    if (row.status !== "DISCONNECTED") {
      throw IntegrationErrors.invalidState(
        "Integration must be disconnected to reconnect",
      );
    }

    const partnerSecret = generatePartnerSecret();
    const ciphertext = encryptPartnerSecret(this.integration, partnerSecret);

    await this.db.transaction(async (tx) => {
      const txRepo = new BillingBabaIntegrationRepository(tx);
      await txRepo.revokeAllCredentials(row.integrationId!);
      await txRepo.insertPartnerCredential({
        integrationId: row.integrationId!,
        secretCiphertext: ciphertext,
        keyVersion: Math.floor(Date.now() / 1000),
        status: "active",
      });
      assertTransition("DISCONNECTED", "CONNECTED");
      await txRepo.updateIntegration(row.id, {
        status: "CONNECTED",
        lastError: null,
      });
    });

    const response = {
      schema_version: 1,
      integration_id: row.integrationId,
      status: "CONNECTED",
      partner_secret: partnerSecret,
    };

    await storeIdempotentResponse(this.db, {
      scope,
      idempotencyKey,
      requestHash,
      response: {
        schema_version: 1,
        integration_id: row.integrationId,
        status: "CONNECTED",
      },
      vendorId,
      integrationId: row.integrationId,
    });

    await recordIntegrationAudit(this.db, {
      integrationId: row.integrationId,
      vendorId,
      eventType: "integration.reconnected",
      actor: "user_jwt",
      accountId: userId,
    });

    return response;
  }

  async verifyPartnerRequest(integrationId: string, nonce: string) {
    const integration = await this.repo.findByIntegrationId(integrationId);
    if (!integration) {
      throw IntegrationErrors.integrationNotFound();
    }
    if (integration.status !== "CONNECTED") {
      throw IntegrationErrors.disconnected();
    }
    const inserted = await this.repo.insertNonce(integrationId, nonce);
    if (!inserted) {
      throw IntegrationErrors.nonceReplay();
    }
    return integration;
  }

  async loadPartnerSecrets(integrationId: string): Promise<string[]> {
    const rows = await this.repo.listVerifiableCredentials(
      integrationId,
      new Date(),
    );
    return rows.map((row) =>
      decryptPartnerSecret(this.integration, row.secretCiphertext),
    );
  }

  partnerPing() {
    return { ok: true };
  }
}
