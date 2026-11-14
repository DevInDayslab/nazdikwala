import type { Env } from "../config/env.js";
import {
  billingBabaListCatalogItems,
  type BbCatalogItem,
} from "../clients/billing-baba-catalog.client.js";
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
    const itemIds: string[] = [];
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
        if (row.billingBabaItemId) {
          itemIds.push(row.billingBabaItemId);
        }
      }
      if (!mappings.nextCursor) {
        break;
      }
      mapCursor = mappings.nextCursor;
    }
    const uniqueIds = [...new Set(itemIds)];
    for (let i = 0; i < uniqueIds.length; i += 50) {
      const chunk = uniqueIds.slice(i, i + 50);
      if (chunk.length === 0) {
        continue;
      }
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
        const mapping = await this.repos.integrationOps.findActiveProductMappingByBbItem(
          integrationId,
          row.billing_baba_item_id,
        );
        if (!mapping?.nazdikwalaProductId) {
          continue;
        }
        const computedAt = new Date(row.computed_at);
        await this.repos.integrationOps.upsertInventoryAvailability({
          productId: mapping.nazdikwalaProductId,
          availableToSell: row.available_to_sell_quantity,
          baseUnit: row.base_unit,
          computedAt,
          staleAfter: null,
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
}
