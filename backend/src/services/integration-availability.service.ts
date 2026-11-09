import type { Repositories } from "../repositories/index.js";
import {
  badRequest,
  forbidden,
  integrationError,
  notFound,
} from "../utils/errors.js";

export class IntegrationAvailabilityService {
  constructor(private readonly repos: Repositories) {}

  private async requireVendorIntegration(userId: string, integrationId: string) {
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
    if (integration.integrationId !== integrationId) {
      throw forbidden("Integration scope mismatch");
    }
    return { vendor, integration };
  }

  async createReservation(
    userId: string,
    body: {
      integration_id: string;
      product_id: string;
      quantity: number;
      nazdikwala_order_id?: string;
      expires_at: string;
      idempotency_key: string;
    },
  ) {
    const { vendor, integration } = await this.requireVendorIntegration(
      userId,
      body.integration_id,
    );
    const product = await this.repos.product.findById(body.product_id);
    if (!product || product.vendorId !== vendor.id) {
      throw forbidden("Product does not belong to this vendor");
    }
    const mapping = await this.repos.integrationOps.findActiveProductMappingByProductId(
      integration.integrationId!,
      body.product_id,
    );
    if (!mapping) {
      throw integrationError(
        "Product is not actively linked to Billing Baba",
        422,
        "UNMAPPED_PRODUCT",
      );
    }
    const qty = body.quantity.toFixed(4);
    const result = await this.repos.integrationOps.reserveQuantityAtomic({
      integrationId: integration.integrationId!,
      vendorId: vendor.id,
      productId: body.product_id,
      quantity: qty,
      orderId: body.nazdikwala_order_id ?? null,
      expiresAt: new Date(body.expires_at),
      idempotencyKey: body.idempotency_key,
    });
    if (!result.ok) {
      throw integrationError(
        "Insufficient available inventory",
        409,
        "INSUFFICIENT_AVAILABLE",
      );
    }
    return {
      reservation_id: result.reservation.id,
      status: result.reservation.status,
    };
  }

  async releaseReservation(userId: string, reservationId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const reservation = await this.repos.integrationOps.findReservation(reservationId);
    if (!reservation || reservation.vendorId !== vendor.id) {
      throw notFound("Reservation not found");
    }
    if (reservation.status !== "ACTIVE") {
      return { reservation_id: reservation.id, status: reservation.status };
    }
    const updated = await this.repos.integrationOps.updateReservation(reservation.id, {
      status: "RELEASED",
    });
    return {
      reservation_id: updated!.id,
      status: updated!.status,
    };
  }

  async consumeReservation(
    userId: string,
    reservationId: string,
    options?: { allowWithoutInvoice?: boolean },
  ) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    const reservation = await this.repos.integrationOps.findReservation(reservationId);
    if (!reservation || reservation.vendorId !== vendor.id) {
      throw notFound("Reservation not found");
    }
    if (reservation.status !== "ACTIVE") {
      return { reservation_id: reservation.id, status: reservation.status };
    }
    if (!options?.allowWithoutInvoice && reservation.orderId) {
      const integration = await this.repos.integration.findByIntegrationId(
        reservation.integrationId,
      );
      if (integration?.integrationId) {
        const invoice = await this.repos.integrationOps.findInvoiceMapping(
          integration.integrationId,
          reservation.orderId,
        );
        if (!invoice) {
          throw integrationError(
            "Invoice not finalized for this order",
            409,
            "INVOICE_NOT_FINALIZED",
          );
        }
      }
    }
    const updated = await this.repos.integrationOps.updateReservation(reservation.id, {
      status: "CONSUMED",
    });
    return {
      reservation_id: updated!.id,
      status: updated!.status,
    };
  }
}
