import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import {
  parseAutoMarkOutOfStockWhenZero,
  parseDefaultPricingSource,
} from "./integration-mapping.service.js";
import {
  badRequest,
  forbidden,
  integrationError,
  isPgUniqueViolation,
  notFound,
} from "../utils/errors.js";

function bbSalePriceToListing(value: string): string {
  const n = Number(value);
  if (!Number.isFinite(n)) {
    return value;
  }
  return n.toFixed(2);
}

export class IntegrationPricingService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  private async requireConnected(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      "BILLING_BABA",
    );
    if (!integration?.integrationId || integration.status !== "CONNECTED") {
      throw notFound("Billing Baba integration is not connected");
    }
    return { vendor, integration, integrationId: integration.integrationId };
  }

  async patchSettings(
    userId: string,
    body: {
      default_marketplace_pricing_source?: string;
      auto_mark_out_of_stock_when_zero?: boolean;
      idempotency_key: string;
    },
    headerIdempotencyKey?: string,
  ) {
    const { vendor, integration, integrationId } =
      await this.requireConnected(userId);
    const idempotencyKey =
      headerIdempotencyKey?.trim() || body.idempotency_key;
    const storageKey = `bb-settings:${vendor.id}:${idempotencyKey}`;
    const existing = await this.repos.order.getIdempotency(storageKey);
    if (existing?.responseBody) {
      return JSON.parse(existing.responseBody);
    }

    const priorSettings = (integration.settings ?? {}) as Record<string, unknown>;
    const priorDefault = parseDefaultPricingSource(priorSettings);
    const settings = { ...priorSettings };
    if (body.default_marketplace_pricing_source !== undefined) {
      settings.default_marketplace_pricing_source =
        body.default_marketplace_pricing_source;
    }
    if (body.auto_mark_out_of_stock_when_zero !== undefined) {
      settings.auto_mark_out_of_stock_when_zero =
        body.auto_mark_out_of_stock_when_zero;
    }
    await this.repos.integration.updateById(integration.id, { settings });

    let pricePolicyReconcileRunId: string | null = null;
    const nextDefault = parseDefaultPricingSource(settings);
    if (
      body.default_marketplace_pricing_source !== undefined &&
      priorDefault !== nextDefault
    ) {
      const running = await this.repos.integrationSync.findRunningSyncRun(
        integrationId,
      );
      if (!running) {
        pricePolicyReconcileRunId = await this.enqueuePriceReconcile(
          integrationId,
          integration.id,
        );
        void this.executePriceRun(pricePolicyReconcileRunId).catch(
          () => undefined,
        );
      }
    }

    const response = {
      schema_version: 1,
      settings: {
        default_marketplace_pricing_source: nextDefault,
        auto_mark_out_of_stock_when_zero:
          parseAutoMarkOutOfStockWhenZero(settings),
      },
      price_policy_reconcile_run_id: pricePolicyReconcileRunId,
    };
    await this.repos.order.saveIdempotency(
      storageKey,
      userId,
      "billing_baba_settings",
      vendor.id,
      JSON.stringify(response),
    );
    return response;
  }

  async triggerPriceReconcile(
    userId: string,
    body: {
      scope: "INHERIT_DEFAULT_ONLY" | "SINGLE_MAPPING";
      entity_mapping_id?: string | null;
      idempotency_key: string;
    },
  ) {
    const { integration, integrationId } = await this.requireConnected(userId);
    if (body.scope === "SINGLE_MAPPING" && !body.entity_mapping_id) {
      throw badRequest("entity_mapping_id is required for SINGLE_MAPPING scope");
    }
    const running = await this.repos.integrationSync.findRunningSyncRun(
      integrationId,
    );
    if (running) {
      return {
        schema_version: 1,
        integration_id: integrationId,
        sync_run_id: running.id,
        reconciliation_status: "IN_PROGRESS",
      };
    }
    const syncRunId = await this.enqueuePriceReconcile(
      integrationId,
      integration.id,
      body.scope === "SINGLE_MAPPING" ? body.entity_mapping_id! : undefined,
    );
    void this.executePriceRun(syncRunId).catch(() => undefined);
    return {
      schema_version: 1,
      integration_id: integrationId,
      sync_run_id: syncRunId,
      reconciliation_status: "IN_PROGRESS",
    };
  }

  async enqueuePriceReconcile(
    integrationId: string,
    vendorIntegrationId: string,
    singleMappingId?: string,
  ) {
    try {
      const run = await this.repos.integrationSync.createSyncRun({
        integrationId,
        vendorIntegrationId,
        runType: "PRICE_POLICY_RECONCILE",
        entityType: "PRODUCT_ITEM",
        phase: "MATCH",
      });
      if (singleMappingId) {
        await this.repos.integrationSync.updateCheckpointByRun(
          run.id,
          { entityMappingCursor: singleMappingId },
        );
      }
      return run.id;
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        const running = await this.repos.integrationSync.findRunningSyncRun(
          integrationId,
        );
        if (running) {
          return running.id;
        }
      }
      throw error;
    }
  }

  async executePriceRun(syncRunId: string) {
    const run = await this.repos.integrationSync.findSyncRunById(syncRunId);
    if (!run) {
      return;
    }
    const integration = await this.repos.integration.findByIntegrationId(
      run.integrationId,
    );
    if (!integration?.integrationId) {
      return;
    }
    const defaultSource = parseDefaultPricingSource(
      (integration.settings ?? {}) as Record<string, unknown>,
    );
    const checkpoint = await this.repos.integrationSync.getOrCreateCheckpoint(run.id);
    let cursor = checkpoint.entityMappingCursor ?? null;
    const limit = 50;
    let processed = 0;

    while (true) {
      await this.repos.integrationOps.touchSyncRunHeartbeat(run.id);
      await this.repos.integrationOps.touchCheckpointHeartbeat(checkpoint.id);
      const page = await this.repos.integrationSync.listMappings({
        integrationId: run.integrationId,
        entityType: "PRODUCT_ITEM",
        mappingStatus: "ACTIVE",
        cursor: cursor ?? undefined,
        limit,
      });
      if (page.data.length === 0) {
        break;
      }
      for (const mapping of page.data) {
        if (checkpoint.entityMappingCursor && mapping.id !== checkpoint.entityMappingCursor && processed === 0) {
          continue;
        }
        const meta = (mapping.metadata ?? {}) as Record<string, unknown>;
        const pricing = (meta.pricing ?? {}) as Record<string, unknown>;
        const override = pricing.marketplace_pricing_source_override as
          | string
          | null
          | undefined;
        if (override != null) {
          continue;
        }
        const effective = defaultSource;
        if (effective !== "BILLING_BABA") {
          continue;
        }
        const bbPrice = pricing.bb_sale_price;
        if (typeof bbPrice === "string" && mapping.nazdikwalaProductId) {
          const target = bbSalePriceToListing(bbPrice);
          const product = await this.repos.product.findById(
            mapping.nazdikwalaProductId,
          );
          if (product && product.price !== target) {
            await this.repos.integrationOps.updateProductPrice(
              mapping.nazdikwalaProductId,
              target,
            );
          }
        }
        processed += 1;
      }
      cursor = page.nextCursor;
      await this.repos.integrationSync.updateCheckpointByRun(run.id, {
        entityMappingCursor: cursor,
      });
      if (!cursor) {
        break;
      }
    }

    await this.repos.integrationSync.updateSyncRun(run.id, {
      status: "COMPLETED",
      completedAt: new Date(),
      percentComplete: 100,
    });
  }

  scheduleSingleMappingReconcile(
    integrationId: string,
    vendorIntegrationId: string,
    entityMappingId: string,
  ) {
    void (async () => {
      const running = await this.repos.integrationSync.findRunningSyncRun(
        integrationId,
      );
      if (running) {
        return;
      }
      const syncRunId = await this.enqueuePriceReconcile(
        integrationId,
        vendorIntegrationId,
        entityMappingId,
      );
      await this.executePriceRun(syncRunId);
    })().catch(() => undefined);
  }
}
