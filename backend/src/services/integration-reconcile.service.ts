import type { Env } from "../config/env.js";
import {
  billingBabaListCatalogItems,
  fetchAllBbCatalogItems,
  fetchBbCatalogItemsCached,
  type BbCatalogItem,
} from "../clients/billing-baba-catalog.client.js";
import {
  filterBbCatalogImportCandidates,
  resolveBbCatalogImageUrl,
} from "./integration-catalog-import.js";
import { fromMinorUnits, parseNumeric } from "../utils/money.js";
import { billingBabaListAvailability } from "../clients/billing-baba-availability.client.js";
import type { Repositories } from "../repositories/index.js";
import type { ReconcileCounters } from "../repositories/integration-sync.repository.js";
import type { BillingBabaService } from "./billing-baba-integration.service.js";
import type { IntegrationPricingService } from "./integration-pricing.service.js";
import {
  assertMappingStatusTransition,
  buildBbItemIndex,
  buildNwBarcodeSkuIndex,
  buildPricingMetadata,
  MARKETPLACE_PRICING_SOURCES,
  matchProductToBbItem,
  parseDefaultPricingSource,
  type MappingStatus,
} from "./integration-mapping.service.js";
import {
  badRequest,
  IntegrationError,
  integrationError,
  isPgUniqueViolation,
  notFound,
  forbidden,
} from "../utils/errors.js";

const PROVIDER = "BILLING_BABA" as const;
const PRODUCT_BATCH = 50;

export class IntegrationReconcileService {
  private pricing: IntegrationPricingService | null = null;

  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly billingBaba: BillingBabaService,
  ) {}

  private bbApiBaseUrl(): string {
    return (
      this.config.integration?.billingBabaApiBaseUrl ??
      this.config.billingBabaApi ??
      ""
    ).replace(/\/$/, "");
  }

  setPricingService(pricing: IntegrationPricingService) {
    this.pricing = pricing;
  }

  scheduleInitialReconcile(integrationId: string) {
    void this.startInitialReconcile(integrationId).catch(() => {
      /* errors recorded on sync run */
    });
  }

  async triggerCatalogReconcile(userId: string) {
    const { integrationId } = await this.requireConnectedIntegration(userId);
    if (await this.repos.integrationSync.findRunningSyncRun(integrationId)) {
      return this.getReconciliationStatus(userId);
    }
    this.scheduleInitialReconcile(integrationId);
    return this.getReconciliationStatus(userId);
  }

  private async startInitialReconcile(integrationId: string) {
    const integration =
      await this.repos.integration.findByIntegrationId(integrationId);
    if (!integration || integration.status !== "CONNECTED") {
      return;
    }
    if (await this.repos.integrationSync.findRunningSyncRun(integrationId)) {
      return;
    }

    try {
      const run = await this.repos.integrationSync.createSyncRun({
        integrationId,
        vendorIntegrationId: integration.id,
        runType: "INITIAL_RECONCILE",
        entityType: "PRODUCT_ITEM",
        phase: "MATCH",
      });
      await this.repos.integrationSync.getOrCreateCheckpoint(run.id);
      await this.executeRun(run.id);
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        return;
      }
      throw error;
    }
  }

  /** Continues a RUNNING sync run from its checkpoint; not wired to HTTP or startup yet. */
  async resumeRun(syncRunId: string) {
    await this.executeRun(syncRunId);
  }

  private async executeRun(syncRunId: string) {
    const run = await this.repos.integrationSync.updateSyncRun(syncRunId, {
      status: "RUNNING",
      errorMessage: null,
    });
    if (!run) {
      return;
    }
    const integration = await this.repos.integration.findByIntegrationId(
      run.integrationId,
    );
    if (!integration?.integrationId) {
      await this.failRun(run.id, integration?.id ?? run.vendorIntegrationId, "Integration not found");
      return;
    }

    const secret = await this.billingBaba.decryptPartnerSecret(integration);
    if (!secret) {
      await this.failRun(
        run.id,
        integration.id,
        "Partner credentials unavailable",
      );
      return;
    }

    const partner = { integrationId: integration.integrationId, secret };
    const checkpoint = await this.repos.integrationSync.getOrCreateCheckpoint(
      syncRunId,
    );
    const counters: ReconcileCounters = {
      ...(run.counters as ReconcileCounters),
    };
    let bbItems: BbCatalogItem[] = [];

    try {
      if (!checkpoint.bbItemsIndexed) {
        let cursor = checkpoint.bbCatalogCursor ?? undefined;
        for (;;) {
          const page = await billingBabaListCatalogItems(this.config, partner, {
            cursor,
            limit: 100,
          });
          bbItems.push(...page.data);
          cursor = page.nextCursor ?? undefined;
          await this.repos.integrationSync.updateCheckpoint(checkpoint.id, {
            bbCatalogCursor: page.nextCursor,
          });
          if (!page.nextCursor) {
            break;
          }
        }
        await this.repos.integrationSync.updateCheckpoint(checkpoint.id, {
          bbItemsIndexed: true,
          bbCatalogCursor: null,
        });
      } else {
        const { items } = await this.paginateAllBbItems(partner);
        bbItems = items;
      }

      const bbIndex = buildBbItemIndex(bbItems);
      const allNwProducts =
        await this.repos.integrationSync.listAllVendorProductsWithMaster(
          integration.vendorId,
        );
      const nwIndex = buildNwBarcodeSkuIndex(allNwProducts);
      const totalProducts = allNwProducts.length;
      const activeBbAssignments = new Map<string, string>();

      let cursor = checkpoint.nwProductCursor ?? null;
      let processed = 0;

      const defaultSource = parseDefaultPricingSource(
        integration.settings as Record<string, unknown>,
      );

      while (true) {
        const batch = await this.repos.integrationSync.listVendorProductsAfterCursor(
          integration.vendorId,
          cursor,
          PRODUCT_BATCH,
        );
        if (batch.length === 0) {
          break;
        }

        await this.repos.integrationOps.touchSyncRunHeartbeat(syncRunId);
        await this.repos.integrationOps.touchCheckpointHeartbeat(checkpoint.id);

        for (const product of batch) {
          let outcome = matchProductToBbItem(product, bbIndex, nwIndex);
          if (
            outcome.mappingStatus === "ACTIVE" &&
            outcome.billingBabaItemId
          ) {
            const takenBy = activeBbAssignments.get(outcome.billingBabaItemId);
            if (takenBy && takenBy !== product.productId) {
              outcome = {
                mappingStatus: "CONFLICT",
                matchMethod: "REJECTED_AMBIGUOUS",
                billingBabaItemId: null,
                bbItem: null,
              };
            } else {
              activeBbAssignments.set(
                outcome.billingBabaItemId,
                product.productId,
              );
            }
          }

          const metadata = buildPricingMetadata({
            defaultSource,
            nwPrice: product.price,
            bbItem: outcome.bbItem,
          });

          const { row, created } =
            await this.repos.integrationSync.upsertProductMapping({
              integrationId: integration.integrationId,
              vendorIntegrationId: integration.id,
              nazdikwalaProductId: product.productId,
              billingBabaItemId: outcome.billingBabaItemId,
              mappingStatus: outcome.mappingStatus,
              matchMethod: outcome.matchMethod,
              metadata,
              matchedAt:
                outcome.mappingStatus === "ACTIVE" ? new Date() : null,
            });

          if (created) {
            counters.created += 1;
          }
          if (row.mappingStatus === "ACTIVE") {
            counters.linked += 1;
          } else if (row.mappingStatus === "CONFLICT") {
            counters.conflicts += 1;
          }

          processed += 1;
          cursor = product.productId;
        }

        const percent =
          totalProducts > 0
            ? Math.min(100, Math.round((processed / totalProducts) * 100))
            : 100;
        await this.repos.integrationSync.updateCheckpoint(checkpoint.id, {
          nwProductCursor: cursor,
        });
        await this.repos.integrationSync.updateSyncRun(syncRunId, {
          counters,
          percentComplete: percent,
        });
      }

      await this.repos.integrationSync.updateSyncRun(syncRunId, {
        status: "COMPLETED",
        counters,
        percentComplete: 100,
        completedAt: new Date(),
      });
      await this.repos.integration.updateById(integration.id, {
        lastSyncAt: new Date(),
        linkHealth: "ok",
        lastError: null,
      });
      await this.syncAvailabilityFromBb(integration.integrationId, partner);
    } catch (error) {
      const message =
        error instanceof Error ? error.message : "Reconcile failed";
      await this.failRun(run.id, integration.id, message, error);
    }
  }

  private async syncAvailabilityFromBb(
    integrationId: string,
    partner: { integrationId: string; secret: string },
  ) {
    const nwProductByBbItem =
      await this.listActiveBbItemProductMap(integrationId);
    await this.syncAvailabilityForBbItems(
      integrationId,
      partner,
      nwProductByBbItem,
    );
  }

  private async listActiveBbItemProductMap(integrationId: string) {
    const nwProductByBbItem = new Map<string, string>();
    let mapCursor: string | undefined;
    for (;;) {
      const mappings = await this.repos.integrationSync.listMappings({
        integrationId,
        entityType: "PRODUCT_ITEM",
        mappingStatus: "ACTIVE",
        cursor: mapCursor,
        limit: 100,
      });
      for (const row of mappings.data) {
        if (row.billingBabaItemId && row.nazdikwalaProductId) {
          nwProductByBbItem.set(row.billingBabaItemId, row.nazdikwalaProductId);
        }
      }
      if (!mappings.nextCursor) {
        break;
      }
      mapCursor = mappings.nextCursor;
    }
    return nwProductByBbItem;
  }

  /** Availability for the given BB item IDs only (used after catalog import). */
  private async syncAvailabilityForBbItems(
    integrationId: string,
    partner: { integrationId: string; secret: string },
    nwProductByBbItem: Map<string, string>,
  ) {
    const uniqueIds = [...new Set(nwProductByBbItem.keys())];
    if (uniqueIds.length === 0) {
      return;
    }
    for (let i = 0; i < uniqueIds.length; i += 50) {
      const chunk = uniqueIds.slice(i, i + 50);
      let page;
      try {
        page = await billingBabaListAvailability(this.config, partner, {
          billingBabaItemIds: chunk,
          limit: chunk.length,
        });
      } catch {
        return;
      }
      for (const row of page.data) {
        const productId = nwProductByBbItem.get(row.billing_baba_item_id);
        if (!productId) {
          continue;
        }
        const computedAt = new Date(row.computed_at);
        await this.repos.integrationOps.upsertInventoryAvailability({
          productId,
          availableToSell: row.available_to_sell_quantity,
          baseUnit: row.base_unit,
          computedAt,
          staleAfter: null,
          integrationUuid: integrationId,
        });
      }
    }
  }

  private async paginateAllBbItems(partner: {
    integrationId: string;
    secret: string;
  }) {
    const items: BbCatalogItem[] = [];
    let cursor: string | undefined;
    for (;;) {
      const page = await billingBabaListCatalogItems(this.config, partner, {
        cursor,
        limit: 100,
      });
      items.push(...page.data);
      if (!page.nextCursor) {
        break;
      }
      cursor = page.nextCursor;
    }
    return { items };
  }

  private async failRun(
    syncRunId: string,
    vendorIntegrationRowId: string,
    message: string,
    error?: unknown,
  ) {
    await this.repos.integrationSync.updateSyncRun(syncRunId, {
      status: "FAILED",
      errorMessage: message,
      completedAt: new Date(),
    });
    const retryable =
      error instanceof Error &&
      "retryable" in error &&
      (error as { retryable?: boolean }).retryable;
    await this.repos.integration.updateById(vendorIntegrationRowId, {
      linkHealth: retryable ? "degraded" : "error",
      lastError: message,
    });
  }

  private async requireConnectedIntegration(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      PROVIDER,
    );
    const integrationId = integration?.integrationId;
    if (!integration || !integrationId || integration.status !== "CONNECTED") {
      throw notFound("Billing Baba integration is not connected");
    }
    return { vendor, integration, integrationId };
  }

  async getReconciliationStatus(userId: string) {
    const { integration, integrationId } =
      await this.requireConnectedIntegration(userId);
    const running = await this.repos.integrationSync.findRunningSyncRun(
      integrationId,
    );
    const latest = await this.repos.integrationSync.findLatestSyncRun(
      integrationId,
      "INITIAL_RECONCILE",
    );
    const run = running ?? latest;
    let reconciliationStatus: string;
    if (running) {
      reconciliationStatus = "IN_PROGRESS";
    } else if (latest?.status === "FAILED") {
      reconciliationStatus = "FAILED";
    } else if (latest?.status === "COMPLETED") {
      reconciliationStatus = "COMPLETED";
    } else {
      reconciliationStatus = "IDLE";
    }
    if (integration.linkHealth === "error" && !running) {
      reconciliationStatus = "FAILED";
    }

    const counters = (run?.counters ?? {
      linked: 0,
      created: 0,
      conflicts: 0,
      failed: 0,
    }) as ReconcileCounters;

    return {
      schema_version: 1 as const,
      integration_id: integrationId,
      reconciliation_status: reconciliationStatus,
      sync_run_id: run?.id ?? null,
      percent_complete: run?.percentComplete ?? 0,
      entity_type: "PRODUCT_ITEM" as const,
      phase: run?.phase ?? "MATCH",
      counters,
      last_error:
        integration.lastError ?? latest?.errorMessage ?? run?.errorMessage ?? null,
      occurred_at: new Date().toISOString(),
    };
  }

  async listEntityMappings(
    userId: string,
    query: {
      entityType?: string;
      mappingStatus?: string;
      cursor?: string;
      limit?: number;
    },
  ) {
    const { integrationId } = await this.requireConnectedIntegration(userId);
    const result = await this.repos.integrationSync.listMappings({
      integrationId,
      entityType: query.entityType as
        | "PRODUCT_ITEM"
        | undefined,
      mappingStatus: query.mappingStatus as MappingStatus | undefined,
      cursor: query.cursor,
      limit: query.limit ?? 50,
    });
    return {
      schema_version: 1 as const,
      data: result.data.map((row) => this.serializeMapping(row)),
      next_cursor: result.nextCursor,
    };
  }

  private serializeMapping(row: {
    id: string;
    entityType: string;
    billingBabaItemId: string | null;
    nazdikwalaProductId: string | null;
    mappingStatus: string;
    matchMethod: string | null;
    metadata: unknown;
  }) {
    const meta = (row.metadata ?? {}) as {
      pricing?: Record<string, unknown>;
    };
    return {
      entity_mapping_id: row.id,
      entity_type: row.entityType,
      billing_baba_item_id: row.billingBabaItemId,
      nazdikwala_product_id: row.nazdikwalaProductId,
      mapping_status: row.mappingStatus,
      match_method: row.matchMethod,
      pricing: meta.pricing ?? {
        marketplace_pricing_source_override: null,
        effective_marketplace_pricing_source: "BILLING_BABA",
      },
    };
  }

  async patchEntityMapping(
    userId: string,
    entityMappingId: string,
    body: {
      schema_version: number;
      mapping_status?: MappingStatus;
      billing_baba_item_id?: string;
      nazdikwala_product_id?: string;
      pricing?: { marketplace_pricing_source_override?: string | null };
      idempotency_key: string;
    },
    headerIdempotencyKey?: string,
  ) {
    const { vendor, integration } = await this.requireConnectedIntegration(userId);
    const idempotencyKey =
      headerIdempotencyKey?.trim() || body.idempotency_key;
    const storageKey = `bb-sync-004:${vendor.id}:${idempotencyKey}`;
    const existing = await this.repos.order.getIdempotency(storageKey);
    if (existing?.responseBody) {
      return JSON.parse(existing.responseBody);
    }

    const mapping = await this.repos.integrationSync.findMappingById(
      entityMappingId,
    );
    if (!mapping || mapping.integrationId !== integration.integrationId) {
      throw notFound("Entity mapping not found");
    }
    if (mapping.vendorIntegrationId !== integration.id) {
      throw forbidden("Entity mapping does not belong to this vendor");
    }

    const defaultSource = parseDefaultPricingSource(
      integration.settings as Record<string, unknown>,
    );
    const nextStatus = body.mapping_status ?? mapping.mappingStatus;
    assertMappingStatusTransition(
      mapping.mappingStatus as MappingStatus,
      nextStatus,
    );

    const bbItemId =
      body.billing_baba_item_id ?? mapping.billingBabaItemId ?? null;
    const nwProductId =
      body.nazdikwala_product_id ?? mapping.nazdikwalaProductId ?? null;

    if (nextStatus === "ACTIVE") {
      if (!bbItemId || !nwProductId) {
        throw badRequest(
          "billing_baba_item_id and nazdikwala_product_id are required for ACTIVE mapping",
        );
      }
      const conflict = await this.repos.integrationSync.findActiveMappingByBbItem(
        integration.integrationId,
        bbItemId,
        mapping.id,
      );
      if (conflict) {
        throw integrationError(
          "Billing Baba item is already mapped to another product",
          409,
          "MAPPING_ALREADY_EXISTS",
        );
      }
    }

    const override = body.pricing?.marketplace_pricing_source_override;
    if (
      override !== undefined &&
      override !== null &&
      !MARKETPLACE_PRICING_SOURCES.includes(
        override as (typeof MARKETPLACE_PRICING_SOURCES)[number],
      )
    ) {
      throw integrationError(
        "Invalid marketplace pricing source",
        400,
        "INVALID_PRICING_SOURCE",
      );
    }

    const meta = (mapping.metadata ?? {}) as Record<string, unknown>;
    const pricing = {
      ...((meta.pricing as Record<string, unknown>) ?? {}),
    };
    if (body.pricing) {
      pricing.marketplace_pricing_source_override =
        body.pricing.marketplace_pricing_source_override ?? null;
      const effective =
        (body.pricing.marketplace_pricing_source_override ??
          null) ?? defaultSource;
      pricing.effective_marketplace_pricing_source = effective;
    }

    const updated = await this.repos.integrationSync.updateMapping(mapping.id, {
      mappingStatus: nextStatus,
      billingBabaItemId: bbItemId,
      nazdikwalaProductId: nwProductId,
      matchMethod: nextStatus === "ACTIVE" ? "MANUAL" : mapping.matchMethod,
      matchedAt: nextStatus === "ACTIVE" ? new Date() : mapping.matchedAt,
      metadata: { ...meta, pricing },
    });

    const response = {
      schema_version: 1,
      data: this.serializeMapping(updated!),
    };
    await this.repos.order.saveIdempotency(
      storageKey,
      userId,
      "billing_baba_sync_004",
      vendor.id,
      JSON.stringify(response),
    );

    if (
      body.pricing?.marketplace_pricing_source_override !== undefined &&
      integration.integrationId &&
      this.pricing
    ) {
      this.pricing.scheduleSingleMappingReconcile(
        integration.integrationId,
        integration.id,
        mapping.id,
      );
    }

    return response;
  }

  async platformTriggerCatalogReconcile(vendorId: string) {
    const integration = await this.repos.integration.findByVendorAndProvider(
      vendorId,
      PROVIDER,
    );
    if (
      !integration?.integrationId ||
      integration.status !== "CONNECTED"
    ) {
      throw notFound("Billing Baba integration is not connected");
    }
    const status = await this.getReconciliationStatusForVendor(vendorId);
    if (status.reconciliation_status !== "IN_PROGRESS") {
      this.scheduleInitialReconcile(integration.integrationId);
    }
    return status;
  }

  async listCatalogImportCandidates(
    userId: string,
    query: { cursor?: string; limit?: number },
  ) {
    const { integration, integrationId } =
      await this.requireConnectedIntegration(userId);
    return this.listImportCandidates(integration, integrationId, query);
  }

  async listCatalogImportCandidatesForPartner(
    integrationId: string,
    query: { cursor?: string; limit?: number },
  ) {
    const integration =
      await this.repos.integration.findByIntegrationId(integrationId);
    if (!integration || integration.status !== "CONNECTED") {
      throw notFound("Billing Baba integration is not connected");
    }
    return this.listImportCandidates(integration, integrationId, query);
  }

  private async listImportCandidates(
    integration: NonNullable<
      Awaited<ReturnType<Repositories["integration"]["findByIntegrationId"]>>
    >,
    integrationId: string,
    query: { cursor?: string; limit?: number },
  ) {
    const secret = await this.billingBaba.decryptPartnerSecret(integration);
    if (!secret) {
      throw integrationError(
        "Billing Baba partner credentials are missing. Disconnect and link again from Integrations.",
        400,
        "PARTNER_CREDENTIALS_UNAVAILABLE",
        false,
      );
    }
    const partner = { integrationId, secret };
    let items: BbCatalogItem[];
    try {
      items = await fetchBbCatalogItemsCached(this.config, partner);
    } catch (error) {
      if (error instanceof IntegrationError) {
        throw error;
      }
      throw integrationError(
        error instanceof Error
          ? error.message
          : "Billing Baba catalog request failed",
        503,
        "BILLING_BABA_CATALOG_ERROR",
        true,
      );
    }
    const mappedIds =
      await this.repos.integrationSync.listMappedBillingBabaItemIds(
        integrationId,
      );
    const page = filterBbCatalogImportCandidates(items, mappedIds, {
      ...query,
      billingBabaApiBaseUrl: this.bbApiBaseUrl(),
    });
    const unmappedCount = items.filter(
      (row) => !row.is_deleted && !mappedIds.has(row.id),
    ).length;
    return {
      schema_version: 1 as const,
      unmapped_count: unmappedCount,
      ...page,
    };
  }

  async importCatalogProducts(
    userId: string,
    body: {
      schema_version: number;
      idempotency_key: string;
      items: Array<{
        billing_baba_item_id: string;
        price_minor?: number;
        mrp_minor?: number;
        is_available?: boolean;
      }>;
    },
    headerIdempotencyKey?: string,
  ) {
    const { vendor, integration, integrationId } =
      await this.requireConnectedIntegration(userId);
    const idempotencyKey =
      headerIdempotencyKey?.trim() || body.idempotency_key;
    return this.runCatalogImport({
      vendorId: vendor.id,
      vendorIntegrationRowId: integration.id,
      integrationId,
      integration,
      idempotencyKey,
      storageUserId: userId,
      items: body.items,
    });
  }

  async importCatalogProductsForPartner(
    integrationId: string,
    body: {
      schema_version: number;
      idempotency_key: string;
      items: Array<{
        billing_baba_item_id: string;
        price_minor?: number;
        mrp_minor?: number;
        is_available?: boolean;
      }>;
    },
  ) {
    const integration =
      await this.repos.integration.findByIntegrationId(integrationId);
    if (!integration || integration.status !== "CONNECTED") {
      throw notFound("Billing Baba integration is not connected");
    }
    const vendor = await this.repos.vendor.findById(integration.vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }
    return this.runCatalogImport({
      vendorId: vendor.id,
      vendorIntegrationRowId: integration.id,
      integrationId,
      integration,
      idempotencyKey: body.idempotency_key,
      storageUserId: vendor.ownerUserId ?? vendor.id,
      items: body.items,
    });
  }

  private async runCatalogImport(input: {
    vendorId: string;
    vendorIntegrationRowId: string;
    integrationId: string;
    integration: NonNullable<
      Awaited<ReturnType<Repositories["integration"]["findByIntegrationId"]>>
    >;
    idempotencyKey: string;
    storageUserId: string;
    items: Array<{
      billing_baba_item_id: string;
      price_minor?: number;
      mrp_minor?: number;
      is_available?: boolean;
    }>;
  }) {
    const storageKey = `bb-catalog-import:${input.vendorId}:${input.idempotencyKey}`;
    const existing = await this.repos.order.getIdempotency(storageKey);
    if (existing?.responseBody) {
      return JSON.parse(existing.responseBody);
    }

    const secret = await this.billingBaba.decryptPartnerSecret(input.integration);
    if (!secret) {
      throw integrationError(
        "Partner credentials unavailable",
        503,
        "PARTNER_CREDENTIALS_UNAVAILABLE",
        true,
      );
    }
    const partner = {
      integrationId: input.integrationId,
      secret,
    };
    const bbItems = await fetchBbCatalogItemsCached(this.config, partner);
    const neededIds = new Set(input.items.map((line) => line.billing_baba_item_id));
    const bbById = new Map(
      bbItems
        .filter((row) => neededIds.has(row.id))
        .map((row) => [row.id, row]),
    );
    const mappedIds =
      await this.repos.integrationSync.listMappedBillingBabaItemIds(
        input.integrationId,
      );
    const defaultSource = parseDefaultPricingSource(
      input.integration.settings as Record<string, unknown>,
    );

    const created: Array<{
      billing_baba_item_id: string;
      nazdikwala_product_id: string;
    }> = [];
    const skipped: Array<{
      billing_baba_item_id: string;
      reason: string;
    }> = [];

    for (const line of input.items) {
      const bbItemId = line.billing_baba_item_id;
      if (mappedIds.has(bbItemId)) {
        skipped.push({
          billing_baba_item_id: bbItemId,
          reason: "ALREADY_MAPPED",
        });
        continue;
      }
      const bbItem = bbById.get(line.billing_baba_item_id);
      if (!bbItem || bbItem.is_deleted) {
        skipped.push({
          billing_baba_item_id: line.billing_baba_item_id,
          reason: "BB_ITEM_NOT_FOUND",
        });
        continue;
      }
      const saleMinor =
        line.price_minor ??
        Math.round(parseNumeric(bbItem.sale_price) * 100);
      const mrpMinor =
        line.mrp_minor ??
        Math.round(parseNumeric(bbItem.mrp ?? bbItem.sale_price) * 100);
      if (mrpMinor < saleMinor) {
        skipped.push({
          billing_baba_item_id: line.billing_baba_item_id,
          reason: "INVALID_PRICE",
        });
        continue;
      }

      const product = await this.repos.catalog.createProduct({
        vendorId: input.vendorId,
        name: bbItem.name.trim() || "Untitled",
        price: fromMinorUnits(saleMinor),
        mrp: fromMinorUnits(mrpMinor),
        quantityLabel: bbItem.base_unit || null,
        imageUrl: resolveBbCatalogImageUrl(
          this.bbApiBaseUrl(),
          bbItem.media?.[0]?.url,
        ),
        isAvailable: line.is_available ?? true,
        needsReview: true,
        supportsPickup: true,
        supportsDelivery: true,
      });

      const metadata = buildPricingMetadata({
        defaultSource,
        nwPrice: product.price,
        bbItem,
      });

      await this.repos.integrationSync.upsertProductMapping({
        integrationId: input.integrationId,
        vendorIntegrationId: input.vendorIntegrationRowId,
        nazdikwalaProductId: product.id,
        billingBabaItemId: bbItem.id,
        mappingStatus: "ACTIVE",
        matchMethod: "MANUAL",
        metadata,
        matchedAt: new Date(),
      });

      mappedIds.add(bbItem.id);
      created.push({
        billing_baba_item_id: bbItem.id,
        nazdikwala_product_id: product.id,
      });
    }

    if (created.length > 0) {
      const nwProductByBbItem = new Map(
        created.map((row) => [
          row.billing_baba_item_id,
          row.nazdikwala_product_id,
        ]),
      );
      await this.syncAvailabilityForBbItems(
        input.integrationId,
        partner,
        nwProductByBbItem,
      );
    }
    await this.repos.integration.updateById(input.vendorIntegrationRowId, {
      lastSyncAt: new Date(),
      linkHealth: "ok",
    });

    const response = {
      schema_version: 1,
      imported_count: created.length,
      skipped,
      created,
    };
    await this.repos.order.saveIdempotency(
      storageKey,
      input.storageUserId,
      "billing_baba_catalog_import",
      input.vendorId,
      JSON.stringify(response),
    );
    return response;
  }

  private async getReconciliationStatusForVendor(vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor?.ownerUserId) {
      throw notFound("Vendor profile not found");
    }
    return this.getReconciliationStatus(vendor.ownerUserId);
  }
}
