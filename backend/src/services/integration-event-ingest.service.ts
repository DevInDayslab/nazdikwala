import type { Repositories } from "../repositories/index.js";
import {
  parseDefaultPricingSource,
} from "./integration-mapping.service.js";
export type SyncEventBody = {
  schema_version: number;
  event_id: string;
  event_type: string;
  integration_id: string;
  occurred_at: string;
  origin_system?: string;
  origin_revision?: string;
  echo_suppress_key?: string;
  data: Record<string, unknown>;
};

function bbSalePriceToListing(value: string): string {
  const n = Number(value);
  if (!Number.isFinite(n)) {
    return value;
  }
  return n.toFixed(2);
}

function isStaleRevision(incoming: string, stored: string): boolean {
  if (!stored) {
    return false;
  }
  const a = Number(incoming);
  const b = Number(stored);
  if (Number.isFinite(a) && Number.isFinite(b)) {
    return a < b;
  }
  return incoming < stored;
}

export class IntegrationEventIngestService {
  constructor(private readonly repos: Repositories) {}

  async ingestBillingBabaEvent(body: SyncEventBody) {
    const { row: eventRow, inserted } = await this.repos.integrationOps.insertEvent({
      integrationId: body.integration_id,
      eventId: body.event_id,
      eventType: body.event_type,
      direction: "INBOUND",
      echoSuppressKey: body.echo_suppress_key ?? null,
      originSystem: body.origin_system ?? null,
      originRevision: body.origin_revision ?? null,
      entityMappingId:
        typeof body.data.entity_mapping_id === "string"
          ? body.data.entity_mapping_id
          : null,
      applyStatus: "RECEIVED",
      payload: body as unknown as Record<string, unknown>,
    });

    if (!inserted) {
      return {
        accepted: true,
        status: eventRow.applyStatus === "APPLIED" ? "APPLIED" : "SKIPPED_ECHO",
      };
    }

    if (body.echo_suppress_key) {
      const prior = await this.repos.integrationOps.findAppliedEchoKey(
        body.integration_id,
        body.echo_suppress_key,
      );
      if (prior) {
        await this.repos.integrationOps.updateEvent(eventRow.id, {
          applyStatus: "SKIPPED_ECHO",
          processedAt: new Date(),
        });
        return { accepted: true, status: "SKIPPED_ECHO" as const };
      }
    }

    const eventType = body.event_type;
    if (eventType.startsWith("sync.product_item.")) {
      return this.applyProductEvent(body, eventRow.id);
    }
    if (
      eventType === "sync.inventory.availability" ||
      eventType === "sync.inventory.movement_recorded"
    ) {
      return this.applyInventoryEvent(body, eventRow.id);
    }

    await this.repos.integrationOps.updateEvent(eventRow.id, {
      applyStatus: "APPLIED",
      processedAt: new Date(),
    });
    return { accepted: true, status: "APPLIED" as const };
  }

  private async applyProductEvent(body: SyncEventBody, eventRecordId: string) {
    const data = body.data as Record<string, unknown>;
    const entityMappingId = String(data.entity_mapping_id ?? "");
    const bbItemId = String(data.billing_baba_item_id ?? "");
    let mapping = entityMappingId
      ? await this.repos.integrationOps.findProductMapping(
          body.integration_id,
          entityMappingId,
        )
      : null;
    if (!mapping && bbItemId) {
      mapping = await this.repos.integrationOps.findActiveProductMappingByBbItem(
        body.integration_id,
        bbItemId,
      );
    }

    if (!mapping || mapping.mappingStatus !== "ACTIVE") {
      await this.repos.integrationOps.updateEvent(eventRecordId, {
        applyStatus: "APPLIED",
        processedAt: new Date(),
        errorCode: "SKIPPED_NON_ACTIVE",
      });
      return { accepted: true, status: "APPLIED" as const };
    }

    const revision = body.origin_revision ?? "";
    const revState = await this.repos.integrationOps.findMappingRevisionState(
      body.integration_id,
      mapping.id,
    );
    if (revision && isStaleRevision(revision, revState.lastBbPriceRevision)) {
      await this.repos.integrationOps.updateEvent(eventRecordId, {
        applyStatus: "STALE_REVISION",
        processedAt: new Date(),
      });
      return { accepted: true, status: "STALE_REVISION" as const };
    }

    const integration = await this.repos.integration.findByIntegrationId(
      body.integration_id,
    );
    const defaultSource = parseDefaultPricingSource(
      (integration?.settings ?? {}) as Record<string, unknown>,
    );
    const meta = (mapping.metadata ?? {}) as Record<string, unknown>;
    const pricing = (meta.pricing ?? {}) as Record<string, unknown>;
    const override = pricing.marketplace_pricing_source_override as
      | string
      | null
      | undefined;
    const effective =
      (override ?? null) ?? (pricing.effective_marketplace_pricing_source as string) ?? defaultSource;

    const changeKind = String(data.change_kind ?? "");
    const fields = (data.fields ?? {}) as Record<string, Record<string, unknown>>;
    const bbPriceField = fields.bb_sale_price;
    const bbPrice =
      bbPriceField && typeof bbPriceField.value === "string"
        ? bbPriceField.value
        : null;

    const nextMeta = { ...meta };
    const nextPricing = { ...pricing };
    if (bbPrice) {
      nextPricing.bb_sale_price = bbPrice;
    }
    if (revision) {
      nextPricing.last_bb_price_revision = revision;
    }
    nextMeta.pricing = nextPricing;

    if (
      effective === "BILLING_BABA" &&
      changeKind === "PRICE_SYNC" &&
      bbPrice &&
      mapping.nazdikwalaProductId
    ) {
      const target = bbSalePriceToListing(bbPrice);
      const product = await this.repos.product.findById(mapping.nazdikwalaProductId);
      if (product && product.price !== target) {
        await this.repos.integrationOps.updateProductPrice(
          mapping.nazdikwalaProductId,
          target,
        );
        nextPricing.nw_marketplace_price = target;
      }
    }

    await this.repos.integrationOps.updateMappingMetadata(mapping.id, nextMeta);
    await this.repos.integrationOps.updateEvent(eventRecordId, {
      applyStatus: "APPLIED",
      processedAt: new Date(),
    });
    if (integration?.id) {
      await this.repos.integration.touchLastEventAt(integration.id);
    }
    return { accepted: true, status: "APPLIED" as const };
  }

  private async applyInventoryEvent(body: SyncEventBody, eventRecordId: string) {
    const data = body.data as Record<string, unknown>;
    let itemId = String(data.billing_baba_item_id ?? "");
    const inventoryPayload = data.inventory as Record<string, unknown> | null;
    if (inventoryPayload?.billing_baba_item_id) {
      itemId = String(inventoryPayload.billing_baba_item_id);
    }
  const qty =
      (inventoryPayload?.available_to_sell_quantity as string | undefined) ??
      (data.available_to_sell_quantity as string | undefined);

    const mapping = itemId
      ? await this.repos.integrationOps.findActiveProductMappingByBbItem(
          body.integration_id,
          itemId,
        )
      : null;

    if (!mapping || mapping.mappingStatus !== "ACTIVE" || !mapping.nazdikwalaProductId) {
      await this.repos.integrationOps.updateEvent(eventRecordId, {
        applyStatus: "APPLIED",
        processedAt: new Date(),
        errorCode: "SKIPPED_NON_ACTIVE",
      });
      return { accepted: true, status: "APPLIED" as const };
    }

    const revision = body.origin_revision ?? "";
    const revState = await this.repos.integrationOps.findMappingRevisionState(
      body.integration_id,
      mapping.id,
    );
    if (revision && isStaleRevision(revision, revState.lastInventoryRevision)) {
      await this.repos.integrationOps.updateEvent(eventRecordId, {
        applyStatus: "STALE_REVISION",
        processedAt: new Date(),
      });
      return { accepted: true, status: "STALE_REVISION" as const };
    }

    if (qty) {
      const computedAt = inventoryPayload?.computed_at
        ? new Date(String(inventoryPayload.computed_at))
        : new Date();
      const staleAfter = inventoryPayload?.stale_after
        ? new Date(String(inventoryPayload.stale_after))
        : null;
      await this.repos.integrationOps.upsertInventoryAvailability({
        productId: mapping.nazdikwalaProductId,
        availableToSell: qty,
        baseUnit: String(inventoryPayload?.base_unit ?? data.base_unit ?? "") || null,
        computedAt,
        staleAfter,
        integrationUuid: body.integration_id,
      });
      const meta = (mapping.metadata ?? {}) as Record<string, unknown>;
      if (revision) {
        meta.last_inventory_revision = revision;
      }
      await this.repos.integrationOps.updateMappingMetadata(mapping.id, meta);
    }

    await this.repos.integrationOps.updateEvent(eventRecordId, {
      applyStatus: "APPLIED",
      processedAt: new Date(),
    });
    return { accepted: true, status: "APPLIED" as const };
  }
}
