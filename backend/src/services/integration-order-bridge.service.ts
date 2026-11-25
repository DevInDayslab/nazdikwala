import { createHash, randomUUID } from "node:crypto";

import type { Repositories } from "../repositories/index.js";
import type { IntegrationOutboxService } from "./integration-outbox.service.js";
import {
  canVendorTransition,
  isBbInboundImmutableOrderStatus,
  isTerminalStatus,
  orderNeedsPreparationFromLines,
  vendorNeedsPreparation,
} from "../domain/order-state-machine.js";
import {
  resolveVendorOrderActions,
  vendorFulfillmentBlockedReason,
} from "../domain/vendor-order-actions.js";
import type { orders } from "../db/schema/index.js";

type OrderStatus = (typeof orders.$inferSelect)["orderStatus"];
import {
  isWithinStockBackfillWindow,
  mapNwOrderStatusToBb,
  shouldEnqueueBillingBabaStockOnFulfillment,
} from "../utils/integration-order-status.js";
import { toMinorUnits } from "../utils/money.js";
import { integrationError, notFound, unprocessable } from "../utils/errors.js";
import type { OrderService } from "./order.service.js";
import type { DeliveryService } from "./delivery.service.js";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import type * as schema from "../db/schema/index.js";
import { IntegrationOpsRepository } from "../repositories/integration-ops.repository.js";
type BbOrderWebhook = {
  schema_version: number;
  event_id: string;
  event_type: string;
  integration_id: string;
  occurred_at: string;
  data: Record<string, unknown>;
};

export class IntegrationOrderBridgeService {
  private readonly pendingSyncs = new Map<string, Promise<void>>();

  constructor(
    private readonly repos: Repositories,
    private readonly outbox: IntegrationOutboxService,
  ) {}

  kickOutbox(limit = 5) {
    void this.outbox.processPending(limit);
  }

  /**
   * Syncs of one order run one at a time, so two triggers for the same change
   * cannot both create its mapping row.
   */
  onOrderChanged(orderId: string): Promise<void> {
    const previous = this.pendingSyncs.get(orderId) ?? Promise.resolve();
    const next: Promise<void> = previous
      .catch(() => undefined)
      .then(() => this.syncOrder(orderId))
      .finally(() => {
        if (this.pendingSyncs.get(orderId) === next) {
          this.pendingSyncs.delete(orderId);
        }
      });
    this.pendingSyncs.set(orderId, next);
    return next;
  }

  private async syncOrder(orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) {
      return;
    }
    await this.enqueueOrderSync(order);
    this.kickOutbox(5);
  }

  async persistOutboxForOrderTx(
    tx: PostgresJsDatabase<typeof schema>,
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
  ) {
    const ops = new IntegrationOpsRepository(tx);
    await this.enqueueOrderSync(order, ops);
  }

  private async enqueueOrderSync(
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
    ops: IntegrationOpsRepository = this.repos.integrationOps,
  ) {
    const integration = await this.repos.integration.findByVendorAndProvider(
      order.vendorId,
      "BILLING_BABA",
    );
    if (!integration?.integrationId || integration.status !== "CONNECTED") {
      return;
    }

    const invoiceMapping = await ops.findInvoiceMapping(
      integration.integrationId,
      order.id,
    );
    const hasInvoice = Boolean(invoiceMapping);
    const bbStatus = mapNwOrderStatusToBb(order.orderStatus, hasInvoice);
    if (!bbStatus) {
      return;
    }

    const payload = await this.buildOrderPayload(
      order,
      integration.integrationId,
    );
    // Everything Billing Baba shows, minus the timestamp: an unchanged order
    // is not re-sent, while a payment, rider or delivery change is.
    const syncHash = createHash("sha256")
      .update(JSON.stringify({ ...payload, snapshot_at: undefined, bbStatus }))
      .digest("hex")
      .slice(0, 32);
    const mapping = await ops.findOrderMapping(
      integration.integrationId,
      order.id,
    );
    // Inside the order's own transaction its items are not readable yet, so
    // that first sync is not marked complete and will be checked again.
    const provisional = ops !== this.repos.integrationOps;
    const metadata = {
      last_bb_status: bbStatus,
      last_enqueued_at: new Date().toISOString(),
      sync_hash: syncHash,
      synced_order_updated_at: provisional
        ? null
        : order.updatedAt.toISOString(),
    };
    const integrationId = integration.integrationId;
    const saveMapping = () =>
      ops.upsertOrderMapping({
        integrationId,
        vendorIntegrationId: integration.id,
        nazdikwalaOrderId: order.id,
        metadata,
      });
    const previous = (mapping?.metadata ?? {}) as Record<string, unknown>;
    if (previous.sync_hash === syncHash) {
      if (previous.synced_order_updated_at !== metadata.synced_order_updated_at) {
        await saveMapping();
      }
      return;
    }

    const envelope = {
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "sync.order.marketplace_created",
      integration_id: integration.integrationId,
      occurred_at: new Date().toISOString(),
      idempotency_key: order.id,
      data: {
        external_order_id: order.id,
        business_id: integration.billingBabaBusinessId,
        order_payload: payload,
        bb_online_order_status: bbStatus,
      },
    };

    await ops.enqueueOutbound({
      integrationId: integration.integrationId,
      vendorIntegrationId: integration.id,
      kind: "ORDER_WEBHOOK",
      idempotencyKey: `order:${order.id}:${syncHash}:${order.updatedAt.getTime()}`,
      movementIntentId: null,
      payload: envelope,
      status: "PENDING",
      attempts: 0,
      nextRetryAt: new Date(),
    });

    await saveMapping();

    if (
      order.orderStatus === "CANCELLED" ||
      order.orderStatus === "REJECTED" ||
      order.orderStatus === "EXPIRED"
    ) {
      await this.releaseReservationsForOrder(order.id);
    }

    if (
      shouldEnqueueBillingBabaStockOnFulfillment(order.orderStatus, hasInvoice) &&
      isWithinStockBackfillWindow(order.deliveredAt ?? order.completedAt)
    ) {
      await this.enqueueMovementForOrder(
        integration.integrationId,
        integration.id,
        order.id,
      );
    }
  }

  private async releaseReservationsForOrder(orderId: string) {
    const active = await this.repos.integrationOps.listReservationsForOrder(orderId);
    for (const reservation of active) {
      await this.repos.integrationOps.updateReservation(reservation.id, {
        status: "RELEASED",
      });
    }
  }

  async buildOrderPayload(
    order: Awaited<ReturnType<Repositories["order"]["findById"]>>,
    integrationId: string,
  ) {
    if (!order) {
      throw notFound("Order not found");
    }
    const items = await this.repos.order.listItems(order.id);
    const lines = [];
    for (const item of items) {
      const mapping = item.productId
        ? await this.repos.integrationOps.findActiveProductMappingByProductId(
            integrationId,
            item.productId,
          )
        : null;
      const mappingStatus = mapping?.mappingStatus ?? "UNMAPPED";
      lines.push({
        line_id: item.id,
        product_id: item.productId,
        product_name_snapshot: item.productNameSnapshot,
        quantity: item.quantity,
        unit_price_minor: toMinorUnits(item.unitPrice),
        unit_name: "piece",
        quantity_label: "",
        mapping_status: mapping?.mappingStatus === "ACTIVE" ? "ACTIVE" : mappingStatus,
        billing_baba_item_id: mapping?.billingBabaItemId ?? null,
      });
    }
    let address: Record<string, unknown> | null = null;
    if (order.deliveryAddressSnapshot) {
      try {
        address = JSON.parse(order.deliveryAddressSnapshot) as Record<string, unknown>;
      } catch {
        address = { formatted: order.deliveryAddressSnapshot };
      }
    }
    const [customer, vendor, delivery, payments, refunds] = await Promise.all([
      this.repos.user.getById(order.userId),
      this.repos.vendor.findById(order.vendorId),
      this.repos.delivery.findCurrentDeliveryForOrder(order.id),
      this.repos.order.listPayments(order.id),
      this.repos.payment.listRefundsForOrder(order.id),
    ]);
    const category = vendor?.categoryId
      ? await this.repos.vendor.findCategoryById(vendor.categoryId)
      : null;
    const needsPreparation = orderNeedsPreparationFromLines(
      items.map((item) => ({ requiresPreparation: item.requiresPreparation })),
      vendorNeedsPreparation(category?.slug),
    );
    const partner = delivery?.deliveryPartnerId
      ? await this.repos.delivery.findPartnerById(delivery.deliveryPartnerId)
      : null;
    const upiPayment = payments.find((row) => row.paymentMode === "DIRECT_UPI");
    const actionsInput = {
      orderStatus: order.orderStatus,
      fulfillmentType: order.fulfillmentType,
      paymentMode: order.paymentMode,
      paymentStatus: order.paymentStatus,
      needsPreparation,
      expiresAt: order.expiresAt,
      platformDeliveryStatus: delivery?.status ?? null,
      hasRider: Boolean(order.riderName?.trim()),
      hasPendingDirectRefund: refunds.some(
        (refund) =>
          refund.status === "PENDING" && refund.provider === "DIRECT_UPI",
      ),
    };

    return {
      schema_version: 1,
      snapshot_at: new Date().toISOString(),
      nazdikwala_order_id: order.id,
      order_number: order.orderNumber,
      vendor_id: order.vendorId,
      integration_id: integrationId,
      order_status: order.orderStatus,
      payment_mode: order.paymentMode,
      payment_status: order.paymentStatus,
      fulfillment_type: order.fulfillmentType,
      placed_at: order.createdAt.toISOString(),
      expires_at: order.expiresAt?.toISOString() ?? null,
      customer_snapshot: {
        name: String(
          customer?.name || address?.name || address?.recipient_name || "",
        ),
        phone: String(customer?.phone || address?.phone || ""),
        address: String(
          address?.formatted ??
            address?.line1 ??
            order.deliveryAddressSnapshot ??
            "",
        ),
      },
      customer_notes: order.customerNotes ?? null,
      needs_preparation: needsPreparation,
      allowed_actions: resolveVendorOrderActions(actionsInput),
      fulfillment_blocked_reason: vendorFulfillmentBlockedReason(actionsInput),
      rider_name: order.riderName || null,
      rider_phone: order.riderPhone || null,
      platform_delivery_status: delivery?.status ?? null,
      delivery_partner: partner
        ? { name: partner.name, phone: partner.phone }
        : null,
      payment_confirmation: upiPayment
        ? {
            status: upiPayment.status,
            claimed_at: upiPayment.createdAt.toISOString(),
            has_screenshot: Boolean(upiPayment.screenshotAssetId),
          }
        : null,
      refunds: refunds.map((refund) => ({
        id: refund.id,
        amount: refund.amount,
        status: refund.status,
        provider: refund.provider,
      })),
      totals: {
        subtotal_minor: toMinorUnits(order.subtotal),
        delivery_fee_minor: toMinorUnits(order.deliveryFee),
        platform_fee_minor: toMinorUnits(order.platformFee),
        tax_minor: toMinorUnits(order.taxAmount),
        discount_minor: toMinorUnits(order.discountAmount),
        total_minor: toMinorUnits(order.totalAmount),
        currency: "INR",
      },
      lines,
      payment_reference: {
        nazdikwala_payment_status: order.paymentStatus,
        provider: order.paymentMode === "RAZORPAY" ? "razorpay" : null,
        reference_note:
          "Marketplace payment; do not capture again in BB",
      },
    };
  }

  async ingestOrderWebhook(body: BbOrderWebhook) {
    const { row: eventRow, inserted } = await this.repos.integrationOps.insertEvent({
      integrationId: body.integration_id,
      eventId: body.event_id,
      eventType: body.event_type,
      direction: "INBOUND",
      applyStatus: "RECEIVED",
      payload: body as unknown as Record<string, unknown>,
    });
    if (!inserted) {
      return { accepted: true };
    }

    const data = body.data as Record<string, unknown>;
    const orderId = String(data.nazdikwala_order_id ?? "");
    if (!orderId) {
      await this.repos.integrationOps.updateEvent(eventRow.id, {
        applyStatus: "FAILED",
        processedAt: new Date(),
        errorCode: "MISSING_ORDER_ID",
      });
      return { accepted: true };
    }

    if (body.event_type === "billing_baba.online_order.status_updated") {
      const bbStatus = String(data.status ?? data.online_order_status ?? "");
      const order = await this.repos.order.findById(orderId);
      if (!order) {
        return { accepted: true };
      }
      const current = order.orderStatus as OrderStatus;
      if (bbStatus === "accepted") {
        if (
          current === "CONFIRMED" ||
          isBbInboundImmutableOrderStatus(current) ||
          !canVendorTransition(current, "CONFIRMED")
        ) {
          await this.repos.integrationOps.updateEvent(eventRow.id, {
            applyStatus: "STALE_REVISION",
            processedAt: new Date(),
            errorCode: "STALE_ORDER_STATUS",
          });
          return { accepted: true };
        }
        await this.repos.order.updateOrderStatus({
          orderId,
          fromStatus: order.orderStatus,
          toStatus: "CONFIRMED",
          timestamps: { acceptedAt: new Date() },
        });
      } else if (bbStatus === "rejected") {
        if (
          isBbInboundImmutableOrderStatus(current) ||
          !canVendorTransition(current, "REJECTED")
        ) {
          await this.repos.integrationOps.updateEvent(eventRow.id, {
            applyStatus: "STALE_REVISION",
            processedAt: new Date(),
            errorCode: "STALE_ORDER_STATUS",
          });
          return { accepted: true };
        }
        await this.repos.order.updateOrderStatus({
          orderId,
          fromStatus: order.orderStatus,
          toStatus: "REJECTED",
          timestamps: { rejectedAt: new Date() },
        });
        await this.releaseReservationsForOrder(orderId);
      }
    }

    if (body.event_type === "sync.invoice.created") {
      const integration = await this.repos.integration.findByIntegrationId(
        body.integration_id,
      );
      if (!integration?.integrationId) {
        return { accepted: true };
      }
      try {
        await this.repos.integrationOps.insertInvoiceMapping({
          integrationId: integration.integrationId,
          vendorIntegrationId: integration.id,
          nazdikwalaOrderId: orderId,
          metadata: {
            billing_baba_sales_document_id: data.billing_baba_sales_document_id,
            document_number: data.document_number,
            invoice_status: data.invoice_status,
          },
        });
      } catch {
        return { accepted: true };
      }
      await this.enqueueMovementForOrder(
        integration.integrationId,
        integration.id,
        orderId,
      );
      const reservations = await this.repos.integrationOps.listReservationsForOrder(orderId);
      for (const reservation of reservations) {
        await this.repos.integrationOps.updateReservation(reservation.id, {
          status: "CONSUMED",
        });
      }
    }

    await this.repos.integrationOps.updateEvent(eventRow.id, {
      applyStatus: "APPLIED",
      processedAt: new Date(),
    });
    await this.repos.integration.touchLastEventAt(
      (await this.repos.integration.findByIntegrationId(body.integration_id))!.id,
    );
    return { accepted: true };
  }

  private async enqueueMovementForOrder(
    integrationId: string,
    vendorIntegrationId: string,
    orderId: string,
  ) {
    const items = await this.repos.order.listItems(orderId);
    for (const item of items) {
      const mapping = item.productId
        ? await this.repos.integrationOps.findActiveProductMappingByProductId(
            integrationId,
            item.productId,
          )
        : null;
      if (!mapping?.billingBabaItemId) {
        continue;
      }
      const movementIntentId = randomUUID();
      const envelope = this.outbox.buildMovementIntentEnvelope({
        integrationId,
        movementIntentId,
        billingBabaItemId: mapping.billingBabaItemId,
        quantity: String(item.quantity),
        unitName: "piece",
        orderId,
      });
      await this.outbox.enqueueMovementIntent({
        integrationId,
        vendorIntegrationId,
        movementIntentId,
        envelope,
        idempotencyKey: `movement:${orderId}:${item.id}`,
      });
    }
    void this.outbox.processPending(10);
  }

  async getOrderBillingBabaRef(userId: string, orderId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const order = await this.repos.order.findByIdForVendor(orderId, vendor.id);
    if (!order) {
      throw notFound("Order not found");
    }
    const integration = await this.repos.integration.findByVendorAndProvider(
      vendor.id,
      "BILLING_BABA",
    );
    if (!integration?.integrationId) {
      throw notFound("Billing Baba integration is not connected");
    }
    const orderMap = await this.repos.integrationOps.findOrderMapping(
      integration.integrationId,
      orderId,
    );
    const invoiceMap = await this.repos.integrationOps.findInvoiceMapping(
      integration.integrationId,
      orderId,
    );
    return {
      schema_version: 1,
      nazdikwala_order_id: orderId,
      integration_id: integration.integrationId,
      order_mapping: orderMap?.metadata ?? null,
      invoice: invoiceMap?.metadata ?? null,
    };
  }

  async patchOrderBillingBabaInternal(
    integrationId: string,
    orderId: string,
    body: Record<string, unknown>,
  ) {
    const integration = await this.repos.integration.findByIntegrationId(integrationId);
    if (!integration?.integrationId) {
      throw notFound("Integration not found");
    }
    await this.repos.integrationOps.upsertOrderMapping({
      integrationId,
      vendorIntegrationId: integration.id,
      nazdikwalaOrderId: orderId,
      metadata: body,
    });
    return { schema_version: 1, ok: true };
  }

  async applyPartnerFulfillment(
    integrationId: string,
    nazdikwalaOrderId: string,
    input: {
      to_status?: "PACKING" | "OUT_FOR_DELIVERY" | "DELIVERED";
      assign_platform_delivery?: boolean;
    },
    deps: { order: OrderService; delivery: DeliveryService },
  ) {
    const integration =
      await this.repos.integration.findByIntegrationId(integrationId);
    if (!integration?.integrationId || integration.status !== "CONNECTED") {
      throw notFound("Integration not connected");
    }

    const vendor = await this.repos.vendor.findById(integration.vendorId);
    if (!vendor?.ownerUserId) {
      throw unprocessable("Vendor owner account is not configured");
    }

    const existing = await this.repos.order.findByIdForVendor(
      nazdikwalaOrderId,
      integration.vendorId,
    );
    if (!existing) {
      throw notFound("Order not found");
    }

    if (input.assign_platform_delivery) {
      await deps.delivery.assignOrder(
        vendor.ownerUserId,
        nazdikwalaOrderId,
        undefined,
        `bb-assign-${randomUUID()}`,
      );
    } else if (input.to_status) {
      await deps.order.updateOrderStatus(
        integration.vendorId,
        nazdikwalaOrderId,
        input.to_status,
        vendor.ownerUserId,
      );
    } else {
      throw integrationError(
        "No fulfillment mutation requested",
        400,
        "VALIDATION_ERROR",
      );
    }

    const refreshed = await this.repos.order.findById(nazdikwalaOrderId);
    return {
      schema_version: 1,
      order_id: nazdikwalaOrderId,
      order_status: refreshed?.orderStatus ?? existing.orderStatus,
      platform_delivery_status:
        (await this.repos.delivery.findCurrentDeliveryForOrder(nazdikwalaOrderId))
          ?.status ?? null,
    };
  }

  linesFinalizeGuard(
    lines: Array<{ mapping_status: string; billing_baba_item_id: string | null }>,
  ) {
    const bad = lines.filter(
      (line) =>
        line.mapping_status !== "ACTIVE" || !line.billing_baba_item_id,
    );
    if (bad.length > 0) {
      throw integrationError(
        "Order has unmapped lines",
        422,
        "UNMAPPED_ORDER_LINE",
      );
    }
  }
}
