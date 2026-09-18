import type { Repositories } from "../repositories/index.js";
import { publishVendorOrderEvent } from "../realtime/vendor-ops-hub.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import {
  badRequest,
  conflict,
  forbidden,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { canVendorTransition } from "../domain/order-state-machine.js";

type DeliveryStatus =
  | "PENDING_ASSIGNMENT"
  | "ASSIGNED"
  | "ACCEPTED"
  | "REJECTED"
  | "PICKED_UP"
  | "OUT_FOR_DELIVERY"
  | "DELIVERED"
  | "FAILED"
  | "CANCELLED";

const PARTNER_TRANSITIONS: Partial<Record<DeliveryStatus, DeliveryStatus[]>> = {
  ASSIGNED: ["ACCEPTED", "REJECTED"],
  ACCEPTED: ["PICKED_UP", "FAILED"],
  PICKED_UP: ["OUT_FOR_DELIVERY", "FAILED"],
  OUT_FOR_DELIVERY: ["DELIVERED", "FAILED"],
};

function serializeDelivery(
  delivery: NonNullable<
    Awaited<ReturnType<Repositories["delivery"]["findDeliveryById"]>>
  >,
  extras?: {
    partnerName?: string | null;
    partnerPhone?: string | null;
  },
) {
  return {
    id: delivery.id,
    orderId: delivery.orderId,
    deliveryPartnerId: delivery.deliveryPartnerId,
    deliveryType: delivery.deliveryType,
    status: delivery.status,
    pickupAddress: delivery.pickupAddress,
    dropoffAddress: delivery.dropoffAddress,
    failureReason: delivery.failureReason,
    assignedAt: delivery.assignedAt?.toISOString() ?? null,
    acceptedAt: delivery.acceptedAt?.toISOString() ?? null,
    pickedUpAt: delivery.pickedUpAt?.toISOString() ?? null,
    deliveredAt: delivery.deliveredAt?.toISOString() ?? null,
    partnerName: extras?.partnerName ?? null,
    partnerPhone: extras?.partnerPhone ?? null,
    createdAt: delivery.createdAt.toISOString(),
    updatedAt: delivery.updatedAt.toISOString(),
  };
}

export class DeliveryService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: { apiEnv: string },
    private readonly notify?: NotificationDispatchService,
  ) {}

  async ensurePartnerProfile(userId: string, phone: string, name?: string | null) {
    const existing = await this.repos.delivery.findPartnerByUserId(userId);
    if (existing) {
      return existing;
    }
    return this.repos.delivery.createPartner({
      userId,
      phone,
      name,
      verificationStatus:
        this.config.apiEnv === "production" ? "PENDING" : "VERIFIED",
    });
  }

  async getMe(userId: string) {
    const partner = await this.requirePartner(userId);
    return this.serializePartner(partner);
  }

  async updateProfile(
    userId: string,
    input: { name?: string; vehicleType?: string },
  ) {
    const partner = await this.requirePartner(userId);
    const updated = await this.repos.delivery.updatePartner(partner.id, {
      name: input.name?.trim() ?? partner.name,
      vehicleType: input.vehicleType?.trim() ?? partner.vehicleType,
    });
    return this.serializePartner(updated!);
  }

  async setAvailability(
    userId: string,
    availabilityStatus: "ONLINE" | "OFFLINE",
  ) {
    const partner = await this.requirePartner(userId);
    if (partner.verificationStatus !== "VERIFIED") {
      throw unprocessable("Partner must be verified before going online");
    }
    if (partner.availabilityStatus === "SUSPENDED") {
      throw forbidden("Partner account is suspended");
    }
    const updated = await this.repos.delivery.updatePartner(partner.id, {
      availabilityStatus,
    });
    return this.serializePartner(updated!);
  }

  async listAssignments(userId: string) {
    const partner = await this.requirePartner(userId);
    const rows = await this.repos.delivery.listAssignmentsForPartner(partner.id);
    return { data: rows.map((row) => serializeDelivery(row)) };
  }

  async getAssignment(userId: string, deliveryId: string) {
    const { partner, delivery } = await this.requireOwnedAssignment(
      userId,
      deliveryId,
    );
    return serializeDelivery(delivery, {
      partnerName: partner.name,
      partnerPhone: partner.phone,
    });
  }

  async acceptAssignment(userId: string, deliveryId: string) {
    const { partner, delivery } = await this.requireOwnedAssignment(
      userId,
      deliveryId,
    );
    if (delivery.status === "ACCEPTED") {
      return serializeDelivery(delivery);
    }
    const updated = await this.transition(delivery, "ACCEPTED", userId, {
      acceptedAt: new Date(),
    });
    await this.syncOrderRider(updated.orderId, partner);
    await this.notifyOrderParties(updated.orderId, "Delivery partner assigned", {
      event: "delivery_accepted",
    });
    return serializeDelivery(updated);
  }

  async rejectAssignment(userId: string, deliveryId: string, reason?: string) {
    const { delivery } = await this.requireOwnedAssignment(userId, deliveryId);
    if (delivery.status === "REJECTED") {
      return serializeDelivery(delivery);
    }
    const updated = await this.transition(delivery, "REJECTED", userId, {
      failureReason: reason?.trim() || "Rejected by partner",
    });
    await this.repos.order.updateRider(updated.orderId, "", "");
    await this.tryAutoAssign(updated.orderId, userId);
    await this.notifyOrderParties(updated.orderId, "Delivery partner declined", {
      event: "delivery_rejected",
    });
    return serializeDelivery(updated);
  }

  async markPickedUp(userId: string, deliveryId: string) {
    const { delivery } = await this.requireOwnedAssignment(userId, deliveryId);
    if (delivery.status === "PICKED_UP" || delivery.status === "OUT_FOR_DELIVERY") {
      return serializeDelivery(delivery);
    }
    const updated = await this.transition(delivery, "PICKED_UP", userId, {
      pickedUpAt: new Date(),
    });
    await this.advanceOrder(updated.orderId, "OUT_FOR_DELIVERY", userId);
    return serializeDelivery(updated);
  }

  async markOutForDelivery(userId: string, deliveryId: string) {
    const { delivery } = await this.requireOwnedAssignment(userId, deliveryId);
    if (delivery.status === "OUT_FOR_DELIVERY") {
      return serializeDelivery(delivery);
    }
    if (delivery.status === "ACCEPTED") {
      await this.transition(delivery, "PICKED_UP", userId, {
        pickedUpAt: new Date(),
      });
    }
    const current = await this.repos.delivery.findDeliveryById(deliveryId);
    const updated = await this.transition(current!, "OUT_FOR_DELIVERY", userId);
    await this.advanceOrder(updated.orderId, "OUT_FOR_DELIVERY", userId);
    return serializeDelivery(updated);
  }

  async markDelivered(userId: string, deliveryId: string) {
    const { delivery } = await this.requireOwnedAssignment(userId, deliveryId);
    if (delivery.status === "DELIVERED") {
      return serializeDelivery(delivery);
    }
    const updated = await this.transition(delivery, "DELIVERED", userId, {
      deliveredAt: new Date(),
    });
    await this.advanceOrder(updated.orderId, "DELIVERED", userId);
    return serializeDelivery(updated);
  }

  async markFailed(userId: string, deliveryId: string, reason?: string) {
    const { delivery } = await this.requireOwnedAssignment(userId, deliveryId);
    if (delivery.status === "FAILED") {
      return serializeDelivery(delivery);
    }
    const updated = await this.transition(delivery, "FAILED", userId, {
      failureReason: reason?.trim() || "Delivery failed",
    });
    await this.repos.order.updateRider(updated.orderId, "", "");
    await this.tryAutoAssign(updated.orderId, userId);
    await this.notifyOrderParties(updated.orderId, "Delivery attempt failed", {
      event: "delivery_failed",
    });
    return serializeDelivery(updated);
  }

  async assignOrder(
    actorUserId: string,
    orderId: string,
    partnerId?: string,
    idempotencyKey?: string,
  ) {
    if (idempotencyKey) {
      const existing = await this.repos.order.getIdempotency(
        `delivery-assign:${orderId}:${idempotencyKey}`,
      );
      if (existing?.responseBody) {
        return JSON.parse(existing.responseBody);
      }
    }

    const order = await this.repos.order.findById(orderId);
    if (!order) {
      throw notFound("Order not found");
    }
    if (order.fulfillmentType !== "PARTNER_DELIVERY") {
      throw unprocessable("Order is not using platform delivery");
    }
    if (
      order.orderStatus !== "CONFIRMED" &&
      order.orderStatus !== "PACKING" &&
      order.orderStatus !== "OUT_FOR_DELIVERY"
    ) {
      throw conflict("Order is not ready for partner assignment");
    }

    const vendor = await this.repos.vendor.findByOwnerUserId(actorUserId);
    if (!vendor || vendor.id !== order.vendorId) {
      throw forbidden("You do not have access to this order");
    }

    const current = await this.repos.delivery.findCurrentDeliveryForOrder(orderId);
    if (current && ["ASSIGNED", "ACCEPTED", "PICKED_UP", "OUT_FOR_DELIVERY"].includes(current.status)) {
      const response = serializeDelivery(current);
      if (idempotencyKey) {
        await this.repos.order.saveIdempotency(
          `delivery-assign:${orderId}:${idempotencyKey}`,
          actorUserId,
          "delivery",
          current.id,
          JSON.stringify(response),
        );
      }
      return response;
    }

    const assigned = partnerId
      ? await this.assignSpecificPartner(orderId, partnerId, actorUserId, order)
      : await this.tryAutoAssign(orderId, actorUserId);

    if (!assigned) {
      throw unprocessable("No available delivery partner");
    }

    if (idempotencyKey) {
      await this.repos.order.saveIdempotency(
        `delivery-assign:${orderId}:${idempotencyKey}`,
        actorUserId,
        "delivery",
        assigned.id,
        JSON.stringify(assigned),
      );
    }
    return assigned;
  }

  async tryAutoAssign(orderId: string, actorUserId?: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order || order.fulfillmentType !== "PARTNER_DELIVERY") {
      return null;
    }

    const current = await this.repos.delivery.findCurrentDeliveryForOrder(orderId);
    if (
      current &&
      ["ASSIGNED", "ACCEPTED", "PICKED_UP", "OUT_FOR_DELIVERY"].includes(
        current.status,
      )
    ) {
      return serializeDelivery(current);
    }

    const excluded = await this.repos.delivery.listRejectedPartnerIdsForOrder(
      orderId,
    );
    const available = await this.repos.delivery.listAssignablePartners(excluded);
    const partner = available[0];
    if (!partner) {
      if (!current) {
        const pending = await this.repos.delivery.createDelivery({
          orderId,
          deliveryType: "PLATFORM",
          status: "PENDING_ASSIGNMENT",
          pickupAddress: { address: null },
          dropoffAddress: { address: order.deliveryAddressSnapshot },
        });
        await this.repos.delivery.appendStatusHistory({
          deliveryId: pending.id,
          toStatus: "PENDING_ASSIGNMENT",
          changedByUserId: actorUserId,
        });
        return serializeDelivery(pending);
      }
      return serializeDelivery(current);
    }

    return this.assignSpecificPartner(orderId, partner.id, actorUserId, order);
  }

  async getOrderDelivery(orderId: string) {
    const current = await this.repos.delivery.findCurrentDeliveryForOrder(orderId);
    if (!current) {
      return null;
    }
    let partnerName: string | null = null;
    let partnerPhone: string | null = null;
    if (current.deliveryPartnerId) {
      const partner = await this.repos.delivery.findPartnerById(
        current.deliveryPartnerId,
      );
      partnerName = partner?.name ?? null;
      partnerPhone = partner?.phone ?? null;
    }
    return serializeDelivery(current, { partnerName, partnerPhone });
  }

  private async assignSpecificPartner(
    orderId: string,
    partnerId: string,
    actorUserId: string | undefined,
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
  ) {
    const partner = await this.repos.delivery.findPartnerById(partnerId);
    if (!partner || partner.verificationStatus !== "VERIFIED") {
      throw notFound("Delivery partner not found");
    }
    if (partner.availabilityStatus !== "ONLINE") {
      throw unprocessable("Delivery partner is not online");
    }

    const current = await this.repos.delivery.findCurrentDeliveryForOrder(orderId);
    if (current && current.status === "PENDING_ASSIGNMENT") {
      const updated = await this.repos.delivery.updateDelivery(current.id, {
        deliveryPartnerId: partner.id,
        status: "ASSIGNED",
        assignedAt: new Date(),
      });
      await this.repos.delivery.appendStatusHistory({
        deliveryId: current.id,
        fromStatus: current.status,
        toStatus: "ASSIGNED",
        changedByUserId: actorUserId,
      });
      await this.syncOrderRider(orderId, partner);
      await this.notify?.notify({
        userId: partner.userId,
        type: "ORDER_UPDATE",
        title: "New delivery assignment",
        body: `Order ${order.orderNumber} is ready for pickup.`,
        data: { orderId, deliveryId: updated!.id, event: "delivery_assigned" },
      });
      return serializeDelivery(updated!);
    }

    const created = await this.repos.delivery.createDelivery({
      orderId,
      deliveryPartnerId: partner.id,
      deliveryType: "PLATFORM",
      status: "ASSIGNED",
      assignedAt: new Date(),
      pickupAddress: { address: null },
      dropoffAddress: { address: order.deliveryAddressSnapshot },
    });
    await this.repos.delivery.appendStatusHistory({
      deliveryId: created.id,
      toStatus: "ASSIGNED",
      changedByUserId: actorUserId,
    });
    await this.syncOrderRider(orderId, partner);
    await this.notify?.notify({
      userId: partner.userId,
      type: "ORDER_UPDATE",
      title: "New delivery assignment",
      body: `Order ${order.orderNumber} is ready for pickup.`,
      data: { orderId, deliveryId: created.id, event: "delivery_assigned" },
    });
    return serializeDelivery(created);
  }

  private async transition(
    delivery: NonNullable<
      Awaited<ReturnType<Repositories["delivery"]["findDeliveryById"]>>
    >,
    toStatus: DeliveryStatus,
    userId: string,
    extra?: Partial<{
      acceptedAt: Date;
      pickedUpAt: Date;
      deliveredAt: Date;
      failureReason: string;
    }>,
  ) {
    const allowed = PARTNER_TRANSITIONS[delivery.status] ?? [];
    if (!allowed.includes(toStatus) && delivery.status !== toStatus) {
      throw conflict("Invalid delivery status transition");
    }
    const updated = await this.repos.delivery.updateDelivery(delivery.id, {
      status: toStatus,
      ...extra,
    });
    await this.repos.delivery.appendStatusHistory({
      deliveryId: delivery.id,
      fromStatus: delivery.status,
      toStatus,
      changedByUserId: userId,
    });
    return updated!;
  }

  private async advanceOrder(
    orderId: string,
    toStatus: "OUT_FOR_DELIVERY" | "DELIVERED",
    userId: string,
  ) {
    const order = await this.repos.order.findById(orderId);
    if (!order) return;
    if (order.orderStatus === toStatus) {
      if (toStatus === "DELIVERED") {
        await this.repos.order.completeIfDelivered(orderId, userId);
      }
      return;
    }
    if (!canVendorTransition(order.orderStatus, toStatus, {
      fulfillmentType: order.fulfillmentType,
    })) {
      if (toStatus === "OUT_FOR_DELIVERY" && order.orderStatus === "CONFIRMED") {
        if (
          canVendorTransition(order.orderStatus, "PACKING", {
            fulfillmentType: order.fulfillmentType,
          })
        ) {
          await this.repos.order.updateOrderStatus({
            orderId,
            fromStatus: order.orderStatus,
            toStatus: "PACKING",
            changedByUserId: userId,
          });
        }
        const packing = await this.repos.order.findById(orderId);
        if (packing && canVendorTransition(packing.orderStatus, toStatus, {
          fulfillmentType: packing.fulfillmentType,
        })) {
          await this.repos.order.updateOrderStatus({
            orderId,
            fromStatus: packing.orderStatus,
            toStatus,
            changedByUserId: userId,
          });
        }
        return;
      }
      return;
    }
    await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus,
      changedByUserId: userId,
      timestamps:
        toStatus === "DELIVERED" ? { deliveredAt: new Date() } : undefined,
    });
    await this.notifyOrderParties(
      orderId,
      `Order is now ${toStatus.replaceAll("_", " ").toLowerCase()}`,
      { event: "order_status", status: toStatus },
    );
    if (toStatus === "DELIVERED") {
      await this.repos.order.completeIfDelivered(orderId, userId);
    }
  }

  private async syncOrderRider(
    orderId: string,
    partner: NonNullable<
      Awaited<ReturnType<Repositories["delivery"]["findPartnerById"]>>
    >,
  ) {
    await this.repos.order.updateRider(
      orderId,
      partner.name?.trim() || "Delivery partner",
      partner.phone,
    );
  }

  private async notifyOrderParties(
    orderId: string,
    title: string,
    data: Record<string, unknown>,
  ) {
    const order = await this.repos.order.findById(orderId);
    if (!order) return;
    publishVendorOrderEvent("order.updated", order);
    await this.notify?.notify({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title,
      body: `Order ${order.orderNumber}: ${title.toLowerCase()}.`,
      data: { orderId, ...data },
    });
    const vendor = await this.repos.vendor.findById(order.vendorId);
    if (vendor?.ownerUserId) {
      await this.notify?.notify({
        userId: vendor.ownerUserId,
        type: "ORDER_UPDATE",
        title,
        body: `Order ${order.orderNumber}: ${title.toLowerCase()}.`,
        data: { orderId, ...data },
      });
    }
  }

  private async requirePartner(userId: string) {
    const partner = await this.repos.delivery.findPartnerByUserId(userId);
    if (!partner) {
      throw notFound("Delivery partner profile not found");
    }
    return partner;
  }

  private async requireOwnedAssignment(userId: string, deliveryId: string) {
    const partner = await this.requirePartner(userId);
    const delivery = await this.repos.delivery.findDeliveryById(deliveryId);
    if (!delivery || delivery.deliveryPartnerId !== partner.id) {
      throw notFound("Assignment not found");
    }
    return { partner, delivery };
  }

  private serializePartner(
    partner: NonNullable<
      Awaited<ReturnType<Repositories["delivery"]["findPartnerById"]>>
    >,
  ) {
    return {
      id: partner.id,
      userId: partner.userId,
      phone: partner.phone,
      name: partner.name,
      vehicleType: partner.vehicleType,
      verificationStatus: partner.verificationStatus,
      availabilityStatus: partner.availabilityStatus,
      createdAt: partner.createdAt.toISOString(),
      updatedAt: partner.updatedAt.toISOString(),
    };
  }
}
