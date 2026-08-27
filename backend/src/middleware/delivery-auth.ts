import type { FastifyReply, FastifyRequest } from "fastify";

import type { deliveryPartners } from "../db/schema/delivery.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { forbidden, notFound, unauthorized } from "../utils/errors.js";

export type DeliveryPartnerRow = typeof deliveryPartners.$inferSelect;

export type DeliveryAuthenticatedRequest = AuthenticatedRequest & {
  deliveryPartner: DeliveryPartnerRow;
};

export async function requireDeliveryPartner(
  request: FastifyRequest,
  _reply: FastifyReply,
) {
  const user = (request as AuthenticatedRequest).user;
  if (!user) {
    throw unauthorized();
  }
  if (user.role !== "DELIVERY_PARTNER") {
    throw forbidden("Delivery partner account required");
  }

  const partner = await request.server.repos!.delivery.findPartnerByUserId(
    user.id,
  );
  if (!partner) {
    throw notFound("Delivery partner profile not found");
  }

  (request as DeliveryAuthenticatedRequest).deliveryPartner = partner;
}
