import { randomUUID } from "node:crypto";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import type { IntegrationConfig } from "../config/integration.config.js";
import { and, desc, eq } from "drizzle-orm";
import * as schema from "../db/schema/index.js";
import { categories } from "../db/schema/categories.js";
import { mediaAssets } from "../db/schema/media.js";
import { vendors } from "../db/schema/vendors.js";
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
import { toAbsolutePublicMediaUrl } from "../utils/integration-public-url.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import { assertVendorLinkPreviewRateLimits } from "./integration-preview-rate-limit.js";
import { encryptIntegrationSecret, decryptIntegrationSecret } from "../utils/integration-credentials.js";
import { shouldNwDisconnectForBillingBabaLinkState } from "./integration-peer-reconcile.js";
import { bbFetch } from "../clients/billing-baba.client.js";
import type { Env } from "../config/env.js";
import { IntegrationError } from "../utils/errors.js";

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

  async vendorPublicDisplay(
    vendorId: string,
    options?: { publicOrigin?: string },
  ) {
    const [vendorRow] = await this.db
      .select({
        name: vendors.name,
        publicShopId: vendors.uniqueNazdikwalaId,
        ownerUserId: vendors.ownerUserId,
        city: vendors.city,
        state: vendors.state,
        imageUrl: vendors.imageUrl,
        verificationStatus: vendors.verificationStatus,
        vendorKind: vendors.vendorKind,
        categoryName: categories.name,
      })
      .from(vendors)
      .leftJoin(categories, eq(vendors.categoryId, categories.id))
      .where(eq(vendors.id, vendorId))
      .limit(1);
    if (!vendorRow) {
      throw IntegrationErrors.integrationNotFound();
    }
    const businessType =
      vendorRow.categoryName?.trim() ||
      (vendorRow.vendorKind === "SERVICE_PROVIDER" ?
        "Service provider"
      : "Retail store");
    let vendorImageUrl =
      toPublicMediaUrl(vendorRow.imageUrl?.trim() || null) ||
      vendorRow.imageUrl?.trim() ||
      null;
    if (!vendorImageUrl && vendorRow.ownerUserId) {
      const [profileAsset] = await this.db
        .select({ id: mediaAssets.id, url: mediaAssets.url })
        .from(mediaAssets)
        .where(
          and(
            eq(mediaAssets.ownerId, vendorRow.ownerUserId),
            eq(mediaAssets.purpose, "profile_image"),
            eq(mediaAssets.status, "UPLOADED"),
          ),
        )
        .orderBy(desc(mediaAssets.createdAt))
        .limit(1);
      if (profileAsset) {
        vendorImageUrl =
          toPublicMediaUrl(profileAsset.url) ??
          `/v1/media/${profileAsset.id}/content`;
      }
    }
    const publicOrigin = options?.publicOrigin?.trim();
    return {
      schema_version: 1 as const,
      vendor_display_name: vendorRow.name?.trim() ?? "",
      public_shop_id: vendorRow.publicShopId?.trim() ?? "",
      vendor_city: vendorRow.city?.trim() || null,
      vendor_state: vendorRow.state?.trim() || null,
      vendor_image_url: toAbsolutePublicMediaUrl(publicOrigin, vendorImageUrl),
      vendor_verified: vendorRow.verificationStatus === "VERIFIED",
      business_type_label: businessType,
    };
  }

  async resyncVendorDisplay(vendorId: string) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row || row.status !== "CONNECTED") {
      throw IntegrationErrors.invalidState("Integration is not connected");
    }
    await this.syncLinkedBusinessDisplayFromBillingBaba(row, vendorId, {
      force: true,
    });
    try {
      await this.bbClient.refreshVendorDisplayOnBillingBaba({
        schema_version: 1,
        nazdikwala_vendor_id: vendorId,
      });
    } catch {
      // ponytail: peer refresh is best-effort; linked business display already updated
    }
    if (row.integrationId) {
      this.onConnected?.(row.integrationId);
    }
    return this.getStatus(vendorId);
  }

  async platformRefreshLinkedBusinessDisplay(vendorId: string) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row || row.status !== "CONNECTED") {
      throw IntegrationErrors.integrationNotFound();
    }
    await this.syncLinkedBusinessDisplayFromBillingBaba(row, vendorId, {
      force: true,
    });
    return { schema_version: 1 as const, ok: true };
  }

  private async syncLinkedBusinessDisplayFromBillingBaba(
    row: NonNullable<Awaited<ReturnType<BillingBabaIntegrationRepository["findVendorIntegration"]>>>,
    vendorId: string,
    options?: { force?: boolean },
  ): Promise<void> {
    const settings =
      (row.settings as {
        billing_baba_business_display_name?: string;
        billing_baba_business_logo_url?: string;
      }) ?? {};
    const businessName =
      settings.billing_baba_business_display_name?.trim() || null;
    const businessLogoUrl =
      typeof settings.billing_baba_business_logo_url === "string"
        ? settings.billing_baba_business_logo_url.trim()
        : null;
    const shouldFetch =
      options?.force === true || !businessName || !businessLogoUrl;
    if (!shouldFetch) {
      return;
    }
    try {
      const display = await this.bbClient.linkedBusinessDisplay({
        schema_version: 1,
        nazdikwala_vendor_id: vendorId,
      });
      const resolved = display.business_display_name?.trim();
      const resolvedLogo = display.business_logo_url?.trim();
      const settingsPatch: Record<string, unknown> = {
        ...(row.settings as Record<string, unknown>),
      };
      if (resolved) {
        settingsPatch.billing_baba_business_display_name = resolved;
      }
      if (resolvedLogo) {
        settingsPatch.billing_baba_business_logo_url = resolvedLogo;
      }
      if (resolved || resolvedLogo || options?.force === true) {
        await this.repo.updateIntegration(row.id, {
          settings: settingsPatch,
          ...(options?.force === true ? { lastSyncAt: new Date() } : {}),
        });
      }
    } catch {
      if (options?.force !== true) {
        // ponytail: best-effort backfill for links created before display names were stored
      }
    }
  }

  private async reconcilePeerDisconnected(
    row: NonNullable<
      Awaited<ReturnType<BillingBabaIntegrationRepository["findVendorIntegration"]>>
    >,
  ): Promise<boolean> {
    if (row.status !== "CONNECTED" || !row.integrationId) {
      return false;
    }
    const peer = await this.bbClient.fetchVendorLinkState(row.vendorId);
    if (!shouldNwDisconnectForBillingBabaLinkState(peer)) {
      return false;
    }
    if (
      peer?.integration_id &&
      peer.integration_id !== row.integrationId
    ) {
      return false;
    }
    await this.disconnectVendorRow(row, { actor: "platform_hmac" });
    return true;
  }

  async getStatus(vendorId: string) {
    let row = await this.repo.findVendorIntegration(vendorId);
    if (row?.status === "CONNECTED" && row.integrationId) {
      const reconciled = await this.reconcilePeerDisconnected(row);
      if (reconciled) {
        row = (await this.repo.findVendorIntegration(vendorId)) ?? row;
      }
    }
    let settings =
      (row?.settings as {
        default_marketplace_pricing_source?: string;
        billing_baba_business_display_name?: string;
        billing_baba_business_logo_url?: string;
      }) ?? {};
    if (!row) {
      return {
        schema_version: 1,
        connected: false,
        status: "PENDING",
        external_store_id: null,
        integration_id: null,
        billing_baba_business_id: null,
        billing_baba_business_name: null,
        last_sync_at: null,
        last_error: null,
        settings: {
          default_marketplace_pricing_source:
            settings.default_marketplace_pricing_source ?? "BILLING_BABA",
        },
        link_health: "error",
        sync_status_message: null,
      };
    }
    const connected = row.status === "CONNECTED";
    if (connected) {
      await this.syncLinkedBusinessDisplayFromBillingBaba(row, vendorId);
    }
    const refreshed = await this.repo.findVendorIntegration(vendorId);
    const activeRow = refreshed ?? row;
    settings =
      (activeRow.settings as {
        default_marketplace_pricing_source?: string;
        billing_baba_business_display_name?: string;
        billing_baba_business_logo_url?: string;
      }) ?? {};
    const businessName =
      settings.billing_baba_business_display_name?.trim() || null;
    const businessLogoUrl =
      typeof settings.billing_baba_business_logo_url === "string"
        ? settings.billing_baba_business_logo_url.trim()
        : null;
    return {
      schema_version: 1,
      connected,
      status: activeRow.status,
      external_store_id: activeRow.externalStoreId,
      integration_id: activeRow.integrationId,
      billing_baba_business_id: activeRow.billingBabaBusinessId,
      billing_baba_business_name: businessName,
      billing_baba_business_logo_url: businessLogoUrl,
      linked_at: activeRow.linkedAt?.toISOString() ?? null,
      last_sync_at: activeRow.lastSyncAt?.toISOString() ?? null,
      last_error: activeRow.lastError,
      settings: {
        default_marketplace_pricing_source:
          settings.default_marketplace_pricing_source ?? "BILLING_BABA",
      },
      link_health:
        activeRow.linkHealth ??
        (connected ? "ok" : activeRow.lastError ? "error" : "degraded"),
      sync_status_message:
        connected && activeRow.linkHealth !== "error" ? "Linked" : null,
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

    let row = await this.repo.findVendorIntegration(vendorId);
    if (!row) {
      row = await this.repo.ensurePendingRow(vendorId);
    }
    await this.repo.updateIntegration(row.id, {
      settings: {
        ...((row.settings as Record<string, unknown>) ?? {}),
        billing_baba_business_display_name: preview.business_display_name,
        ...(preview.business_logo_url?.trim() ?
          {
            billing_baba_business_logo_url: preview.business_logo_url.trim(),
          }
        : {}),
      },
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
      const businessDisplayName =
        authorize.business_display_name?.trim() || null;

      const existingForLink =
        await this.repo.findVendorIntegration(input.vendorId);
      if (
        existingForLink?.integrationId &&
        existingForLink.integrationId !== integrationId
      ) {
        throw IntegrationErrors.peerError(
          "Billing Baba returned a different integration_id than this vendor's prior link. Use the correct Billing Baba business or contact support.",
          409,
          false,
        );
      }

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
            ...(businessDisplayName ?
              { billing_baba_business_display_name: businessDisplayName }
            : {}),
            ...(authorize.business_logo_url?.trim() ?
              {
                billing_baba_business_logo_url:
                  authorize.business_logo_url.trim(),
              }
            : {}),
          },
        });
      });

      const vendorDisplay = await this.vendorPublicDisplay(input.vendorId);
      const nazdikwalaPartnerSecret = generatePartnerSecret();
      const complete = await this.bbClient.linkComplete({
        schema_version: 1,
        authorization_code: authorizationCode,
        nazdikwala_vendor_id: input.vendorId,
        integration_id: integrationId,
        idempotency_key: input.idempotencyKey,
        nazdikwala_partner_secret: nazdikwalaPartnerSecret,
        ...(vendorDisplay.vendor_display_name ?
          { nazdikwala_vendor_display_name: vendorDisplay.vendor_display_name }
        : {}),
        ...(vendorDisplay.public_shop_id ?
          { nazdikwala_public_shop_id: vendorDisplay.public_shop_id }
        : {}),
        ...(vendorDisplay.vendor_city ?
          { nazdikwala_vendor_city: vendorDisplay.vendor_city }
        : {}),
        ...(vendorDisplay.vendor_state ?
          { nazdikwala_vendor_state: vendorDisplay.vendor_state }
        : {}),
        ...(vendorDisplay.vendor_image_url ?
          { nazdikwala_vendor_image_url: vendorDisplay.vendor_image_url }
        : {}),
        nazdikwala_vendor_verified: vendorDisplay.vendor_verified === true,
        ...(vendorDisplay.business_type_label ?
          { nazdikwala_business_type: vendorDisplay.business_type_label }
        : {}),
      });

      if (complete.integration_id !== integrationId) {
        throw IntegrationErrors.peerError(
          "Billing Baba link complete returned an unexpected integration_id",
          409,
          false,
        );
      }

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
        nazdikwalaPartnerSecret,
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
    nazdikwalaPartnerSecret: string;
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

      // Billing Baba returns partner_secret only when it has just stored both
      // new keys, so every key from an earlier pairing must be replaced here.
      // A replayed completion returns none and leaves the stored keys alone.
      if (input.partnerSecret) {
        await txRepo.revokeAllCredentials(row.integrationId);
        for (const secret of [
          input.partnerSecret,
          input.nazdikwalaPartnerSecret,
        ]) {
          await txRepo.insertPartnerCredential({
            integrationId: row.integrationId,
            secretCiphertext: encryptPartnerSecret(this.integration, secret),
            keyVersion: Math.floor(Date.now() / 1000),
            status: "active",
          });
        }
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
        // Signs our calls to Billing Baba.
        integrationPatch.outboundPartnerSecretCiphertext = encryptIntegrationSecret(
          input.partnerSecret,
          this.integrationCredentialsKey,
          { aad: input.integrationId },
        );
        integrationPatch.outboundPartnerSecretPreviousCiphertext = null;
        integrationPatch.outboundPartnerSecretRotatedAt = null;
        integrationPatch.outboundPartnerSecretRevokedAt = null;
        // Verifies Billing Baba's calls to us.
        integrationPatch.inboundPartnerSecretCiphertext =
          encryptIntegrationSecret(
            input.nazdikwalaPartnerSecret,
            this.integrationCredentialsKey,
            { aad: input.integrationId },
          );
        integrationPatch.inboundPartnerSecretPreviousCiphertext = null;
        integrationPatch.inboundPartnerSecretRotatedAt = null;
        integrationPatch.inboundPartnerSecretRevokedAt = null;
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

  platformLinkState(vendorId: string) {
    return this.vendorLinkStateFor(vendorId);
  }

  async platformDisconnect(input: {
    nazdikwala_vendor_id: string;
    integration_id: string;
  }) {
    const vendorId = input.nazdikwala_vendor_id?.trim();
    const integrationId = input.integration_id?.trim();
    if (!vendorId || !integrationId) {
      throw IntegrationErrors.invalidState(
        "nazdikwala_vendor_id and integration_id required",
      );
    }
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row) {
      return {
        schema_version: 1 as const,
        ok: true,
        status: "DISCONNECTED",
        already_disconnected: true,
      };
    }
    if (row.status !== "CONNECTED") {
      return {
        schema_version: 1 as const,
        ok: true,
        status: "DISCONNECTED",
        already_disconnected: true,
      };
    }
    if (row.integrationId !== integrationId) {
      throw IntegrationErrors.invalidState("integration_id mismatch");
    }
    await this.disconnectVendorRow(row, {
      actor: "platform_hmac",
    });
    return {
      schema_version: 1 as const,
      ok: true,
      status: "DISCONNECTED",
      integration_id: integrationId,
    };
  }

  private vendorLinkStateFor(vendorId: string) {
    return this.repo.findVendorIntegration(vendorId).then((row) => {
      const connected = row?.status === "CONNECTED";
      return {
        schema_version: 1 as const,
        connected,
        status: row?.status ?? "PENDING",
        integration_id: row?.integrationId?.trim() || null,
      };
    });
  }

  private async disconnectVendorRow(
    row: NonNullable<
      Awaited<ReturnType<BillingBabaIntegrationRepository["findVendorIntegration"]>>
    >,
    audit: {
      actor: "user_jwt" | "platform_hmac";
      userId?: string;
    },
  ): Promise<string> {
    if (row.status === "DISCONNECTED") {
      return row.integrationId ?? "";
    }
    const integrationId = row.integrationId;
    if (!integrationId) {
      throw IntegrationErrors.invalidState("Integration has no integration_id");
    }
    const preservedSettings = (row.settings ?? {}) as Record<string, unknown>;
    await this.db.transaction(async (tx) => {
      const txRepo = new BillingBabaIntegrationRepository(tx);
      await txRepo.revokeAllCredentials(integrationId);
      await recordIntegrationAudit(tx, {
        integrationId,
        vendorId: row.vendorId,
        eventType: "integration.disconnected",
        actor: audit.actor,
        accountId: audit.userId,
      });
      assertTransition("CONNECTED", "DISCONNECTED");
      await txRepo.updateIntegration(row.id, {
        status: "DISCONNECTED",
        lastError: null,
        settings: preservedSettings,
        outboundPartnerSecretCiphertext: null,
        outboundPartnerSecretPreviousCiphertext: null,
        outboundPartnerSecretRotatedAt: null,
        outboundPartnerSecretRevokedAt: new Date(),
        inboundPartnerSecretCiphertext: null,
        inboundPartnerSecretPreviousCiphertext: null,
        inboundPartnerSecretRotatedAt: null,
        inboundPartnerSecretRevokedAt: new Date(),
      });
    });
    return integrationId;
  }

  async disconnect(vendorId: string, userId: string) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row) {
      throw IntegrationErrors.integrationNotFound();
    }
    if (row.status !== "CONNECTED" || !row.integrationId) {
      return {
        schema_version: 1,
        integration_id: row.integrationId,
        status: "DISCONNECTED",
        already_disconnected: true,
        message: "Billing Baba integration is already disconnected.",
      };
    }

    const integrationId = await this.disconnectVendorRow(row, {
      actor: "user_jwt",
      userId,
    });

    void this.bbClient
      .platformDisconnect({
        schema_version: 1,
        nazdikwala_vendor_id: vendorId,
      })
      .catch(() =>
        recordIntegrationAudit(this.db, {
          integrationId,
          vendorId,
          eventType: "integration.disconnected_peer_failed",
          actor: "user_jwt",
          accountId: userId,
        }),
      );

    return {
      schema_version: 1,
      integration_id: integrationId,
      status: "DISCONNECTED",
      message: "Disconnected from Billing Baba.",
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
      const locked = await txRepo.lockVendorIntegrationRow(vendorId);
      if (!locked?.integrationId) {
        throw IntegrationErrors.integrationNotFound();
      }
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
      if (this.integrationCredentialsKey) {
        const inboundPatch: Partial<typeof vendorIntegrations.$inferInsert> = {};
        if (locked.inboundPartnerSecretCiphertext) {
          inboundPatch.inboundPartnerSecretPreviousCiphertext =
            locked.inboundPartnerSecretCiphertext;
          inboundPatch.inboundPartnerSecretRotatedAt = new Date();
        }
        inboundPatch.inboundPartnerSecretCiphertext = encryptIntegrationSecret(
          partnerSecret,
          this.integrationCredentialsKey,
          { aad: locked.integrationId },
        );
        await txRepo.updateIntegration(locked.id, inboundPatch);
      }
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
    _userId: string,
    _idempotencyKey: string,
  ) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row) {
      throw IntegrationErrors.integrationNotFound();
    }
    if (row.status !== "DISCONNECTED") {
      throw IntegrationErrors.invalidState(
        "Integration must be disconnected to reconnect",
      );
    }
    throw IntegrationErrors.reconnectRequiresRelink();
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

  private decryptOutboundPartnerSecretForRow(
    row: NonNullable<Awaited<ReturnType<BillingBabaIntegrationRepository["findVendorIntegration"]>>>,
  ): string | null {
    if (!this.integrationCredentialsKey || !row.integrationId) {
      return null;
    }
    if (!row.outboundPartnerSecretCiphertext) {
      return null;
    }
    try {
      return decryptIntegrationSecret(
        row.outboundPartnerSecretCiphertext,
        this.integrationCredentialsKey,
        { aad: row.integrationId },
      );
    } catch {
      return null;
    }
  }

  async pingBillingBabaPeer(vendorId: string, appConfig: Env) {
    const row = await this.repo.findVendorIntegration(vendorId);
    if (!row?.integrationId || row.status !== "CONNECTED") {
      throw IntegrationErrors.invalidState(
        "Integration must be connected to test the Billing Baba connection",
      );
    }
    const secret = this.decryptOutboundPartnerSecretForRow(row);
    if (!secret) {
      throw IntegrationErrors.notConfigured();
    }

    const body = JSON.stringify({ schema_version: 1 });
    let response: Response;
    try {
      response = await bbFetch(
        appConfig,
        "/integrations/nazdikwala/partner/ping",
        { method: "POST", body },
        { integrationId: row.integrationId, secret },
      );
    } catch (error) {
      if (error instanceof IntegrationError) {
        if (
          error.code === "BILLING_BABA_UNAVAILABLE" ||
          error.code === "BILLING_BABA_TIMEOUT"
        ) {
          throw IntegrationErrors.peerUnreachable();
        }
        throw error;
      }
      throw IntegrationErrors.peerUnreachable();
    }

    if (response.status === 200) {
      await this.repo.updateIntegration(row.id, {
        lastBbContactAt: new Date(),
      });
      return { schema_version: 1 as const, ok: true as const };
    }
    if (response.status === 401 || response.status === 403) {
      throw IntegrationErrors.peerCredentialsRejected();
    }
    if (response.status === 404) {
      throw IntegrationErrors.peerNotReady();
    }
    if (response.status === 503 || response.status === 502) {
      throw IntegrationErrors.peerUnreachable();
    }
    throw IntegrationErrors.peerError(
      "Billing Baba connection test failed",
      response.status >= 500 ? 503 : response.status,
      response.status >= 500,
    );
  }
}
