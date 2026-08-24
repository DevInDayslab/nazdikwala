import type { FastifyReply, FastifyRequest } from "fastify";

import type { vendors } from "../db/schema/vendors.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { forbidden, notFound, unauthorized } from "../utils/errors.js";

export type VendorRow = typeof vendors.$inferSelect;

export type VendorAuthenticatedRequest = AuthenticatedRequest & {
  vendor: VendorRow;
};

export async function requireVendor(
  request: FastifyRequest,
  _reply: FastifyReply,
) {
  const user = (request as AuthenticatedRequest).user;
  if (!user) {
    throw unauthorized();
  }
  if (user.role !== "VENDOR") {
    throw forbidden("Vendor account required");
  }

  const vendor = await request.server.repos!.vendor.findByOwnerUserId(user.id);
  if (!vendor) {
    throw notFound("Vendor profile not found");
  }

  (request as VendorAuthenticatedRequest).vendor = vendor;
}

export async function requireVendorOwnership(
  request: FastifyRequest,
  _reply: FastifyReply,
) {
  const user = (request as AuthenticatedRequest).user;
  const { vendorId } = request.params as { vendorId: string };
  if (!user) {
    throw unauthorized();
  }

  const vendor = await request.server.repos!.vendor.findById(vendorId);
  if (!vendor) {
    throw forbidden("You do not have access to this vendor");
  }
  if (!vendor.ownerUserId) {
    if (process.env.API_ENV === "production") {
      throw forbidden("You do not have access to this vendor");
    }
    return;
  }
  if (vendor.ownerUserId !== user.id) {
    throw forbidden("You do not have access to this vendor");
  }
}
