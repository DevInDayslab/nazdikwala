import { randomUUID } from "node:crypto";
import type { z } from "zod";

import type { Repositories } from "../repositories/index.js";
import type { partnerOrderActionBodySchema } from "../validators/billing-baba-integration.js";
import { mapNwOrderStatusToBb } from "../utils/integration-order-status.js";
import { notFound } from "../utils/errors.js";
import type { DeliveryService } from "./delivery.service.js";
import type { IntegrationOrderBridgeService } from "./integration-order-bridge.service.js";
import type { MediaService } from "./media.service.js";
import type { OrderService } from "./order.service.js";
import { requirePartnerShop } from "./integration-partner-shop.js";

export type PartnerOrderAction = z.infer<typeof partnerOrderActionBodySchema>;

/**
 * Order management for the linked Billing Baba shop. Every action runs through
 * the same services as the vendor apps, on behalf of the shop owner, and
 * answers with the resulting order so the partner never guesses its state.
 */
export class IntegrationOrderPartnerService {
  constructor(
    private readonly repos: Repositories,
    private readonly deps: {
      order: OrderService;
      delivery: DeliveryService;
      media: MediaService;
      orderBridge: IntegrationOrderBridgeService;
    },
  ) {}

  async getSnapshot(integrationId: string, orderId: string) {
    const context = await this.requireOrder(integrationId, orderId);
    // Reading as the shop first applies any acceptance or dispute timeout.
    await this.deps.order.getOrder(context.ownerUserId, orderId, {
      vendorId: context.vendorId,
    });
    const snapshot = await this.buildSnapshot(integrationId, orderId);
    if (!snapshot) {
      throw notFound("Order not found");
    }
    return { schema_version: 1, ...snapshot };
  }

  /** Current state of several orders; ids that are not this shop's are skipped. */
  async listSnapshots(integrationId: string, orderIds: string[]) {
    const { vendorId } = await this.requireShop(integrationId);
    const snapshots = [];
    for (const orderId of orderIds) {
      const order = await this.repos.order.findByIdForVendor(orderId, vendorId);
      if (!order) continue;
      const snapshot = await this.buildSnapshot(integrationId, orderId);
      if (snapshot) snapshots.push(snapshot);
    }
    return { schema_version: 1, orders: snapshots };
  }

  async applyAction(
    integrationId: string,
    orderId: string,
    input: PartnerOrderAction,
  ) {
    const { ownerUserId, vendorId } = await this.requireOrder(
      integrationId,
      orderId,
    );
    const { order, delivery } = this.deps;

    switch (input.action) {
      case "accept":
        await order.acceptOrder(vendorId, orderId, ownerUserId);
        break;
      case "reject":
        await order.rejectOrder(vendorId, orderId, input.reason, ownerUserId);
        break;
      case "set_status":
        await order.updateOrderStatus(
          vendorId,
          orderId,
          input.to_status,
          ownerUserId,
        );
        break;
      case "assign_delivery_partner":
        await delivery.assignOrder(
          ownerUserId,
          orderId,
          undefined,
          `bb-assign-${randomUUID()}`,
        );
        break;
      case "assign_rider":
        await order.assignRider(
          vendorId,
          orderId,
          ownerUserId,
          input.rider_name,
          input.rider_phone,
        );
        break;
      case "confirm_payment":
        await order.confirmPayment(ownerUserId, orderId, "vendor", vendorId);
        break;
      case "deny_payment":
        await order.denyPayment(ownerUserId, orderId, vendorId, input.reason);
        break;
      case "confirm_refund":
        await order.confirmVendorHandledRefund(ownerUserId, orderId);
        break;
    }

    // Not every action publishes an order event, so queue the sync explicitly.
    await this.deps.orderBridge.onOrderChanged(orderId);
    return this.getSnapshot(integrationId, orderId);
  }

  async getPaymentScreenshot(integrationId: string, orderId: string) {
    const { ownerUserId, vendorId } = await this.requireOrder(
      integrationId,
      orderId,
    );
    const payment = await this.repos.order.findLatestDirectUpiPayment(orderId);
    if (!payment?.screenshotAssetId) {
      throw notFound("No payment screenshot for this order");
    }
    const content = await this.deps.media.readContent(
      ownerUserId,
      payment.screenshotAssetId,
      vendorId,
    );
    return {
      schema_version: 1,
      mime_type: content.mimeType,
      content_base64: content.bytes.toString("base64"),
    };
  }

  async listDeliveryContacts(integrationId: string) {
    const { vendorId } = await this.requireShop(integrationId);
    const contacts = await this.repos.vendor.listDeliveryContacts(vendorId);
    return {
      schema_version: 1,
      contacts: contacts.map((contact) => ({
        id: contact.id,
        name: contact.name,
        phone: contact.phone,
      })),
    };
  }

  private async buildSnapshot(integrationId: string, orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) return null;
    const invoice = await this.repos.integrationOps.findInvoiceMapping(
      integrationId,
      orderId,
    );
    const bbStatus = mapNwOrderStatusToBb(order.orderStatus, Boolean(invoice));
    if (!bbStatus) return null;
    return {
      external_order_id: order.id,
      bb_online_order_status: bbStatus,
      order_payload: await this.deps.orderBridge.buildOrderPayload(
        order,
        integrationId,
      ),
    };
  }

  private requireShop(integrationId: string) {
    return requirePartnerShop(this.repos, integrationId);
  }

  private async requireOrder(integrationId: string, orderId: string) {
    const shop = await this.requireShop(integrationId);
    const order = await this.repos.order.findByIdForVendor(
      orderId,
      shop.vendorId,
    );
    if (!order) {
      throw notFound("Order not found");
    }
    return shop;
  }
}
