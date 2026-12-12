import type { Repositories } from "../repositories/index.js";
import { notFound, unprocessable } from "../utils/errors.js";

/**
 * The shop a connected partner integration speaks for. Partner requests act as
 * the shop owner, so they see exactly what the vendor apps see.
 */
export async function requirePartnerShop(
  repos: Repositories,
  integrationId: string,
) {
  const integration =
    await repos.integration.findByIntegrationId(integrationId);
  if (!integration?.integrationId || integration.status !== "CONNECTED") {
    throw notFound("Integration not connected");
  }
  const vendor = await repos.vendor.findById(integration.vendorId);
  if (!vendor?.ownerUserId) {
    throw unprocessable("Vendor owner account is not configured");
  }
  return {
    vendorId: vendor.id,
    ownerUserId: vendor.ownerUserId,
    orderInboxEnabled: vendor.orderInboxNotificationsEnabled !== false,
  };
}
