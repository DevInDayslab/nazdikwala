import { apiRequest } from "./api-client";
import {
  parseIntegrationStatus,
  parseLinkPreview,
  type BillingBabaIntegrationStatus,
  type BillingBabaLinkPreview,
} from "./billing-baba-integration-types";
import { persistAuthSession } from "./auth-storage";
import { paymentConfirmPayload, tenDigitPhone } from "./vendor-home";
import type { AuthSession, VendorOperatingHour, VendorProfile } from "./types";

function newIdempotencyKey(): string {
  if (typeof crypto !== "undefined" && crypto.randomUUID) {
    return crypto.randomUUID();
  }
  return `idem-${Date.now()}-${Math.random().toString(36).slice(2)}`;
}

function query(params: Record<string, string | number | boolean | undefined>) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== "") search.set(key, String(value));
  }
  const encoded = search.toString();
  return encoded ? `?${encoded}` : "";
}

export async function checkVendorPhone(phone: string) {
  return apiRequest<{ allowed: boolean; message?: string }>(
    "/auth/vendor/phone/check",
    { method: "POST", auth: false, body: { phone: tenDigitPhone(phone) } },
  );
}

export async function requestVendorOtp(phone: string) {
  return apiRequest("/auth/vendor/otp/request", {
    method: "POST",
    auth: false,
    body: { phone: tenDigitPhone(phone) },
  });
}

export async function resendVendorOtp(phone: string) {
  return requestVendorOtp(phone);
}

export async function verifyVendorOtp(phone: string, otp: string) {
  const session = await apiRequest<AuthSession>("/auth/vendor/otp/verify", {
    method: "POST",
    auth: false,
    body: { phone: tenDigitPhone(phone), otp },
  });
  persistAuthSession(session);
  return session;
}

export async function loginVendorWithMsg91(phone: string, accessToken: string) {
  const session = await apiRequest<AuthSession>("/auth/vendor/login", {
    method: "POST",
    auth: false,
    body: { phone: tenDigitPhone(phone), access_token: accessToken },
  });
  persistAuthSession(session);
  return session;
}

export async function fetchMyVendor(): Promise<VendorProfile | null> {
  try {
    return await apiRequest<VendorProfile>("/vendors/me");
  } catch (error) {
    const status = (error as { statusCode?: number }).statusCode;
    if (status === 404 || status === 403) return null;
    throw error;
  }
}

export async function createVendor(body: Record<string, unknown>) {
  return apiRequest<VendorProfile>("/vendors", { method: "POST", body });
}

export async function updateVendorProfile(body: Record<string, unknown>) {
  return apiRequest<VendorProfile>("/vendors/me", { method: "PATCH", body });
}

export async function updateVendorStatus(operationalStatus: string) {
  return apiRequest<VendorProfile>("/vendors/me/status", {
    method: "PATCH",
    body: { operationalStatus },
  });
}

export async function updateOperatingHours(operatingHours: VendorOperatingHour[]) {
  return apiRequest<VendorProfile>("/vendors/me/operating-hours", {
    method: "PUT",
    body: { operatingHours },
  });
}

export async function updatePaymentProfile(body: Record<string, unknown>) {
  await apiRequest("/vendors/me/payment-profile", { method: "PATCH", body });
  return fetchMyVendor();
}

export async function fetchDashboard() {
  return apiRequest<Record<string, unknown>>("/vendors/me/dashboard");
}

export async function listCoupons() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/vendors/me/coupons",
  );
}

export async function createCoupon(body: {
  code: string;
  discountType: string;
  discountValue: number;
  minimumOrderValue: number;
}) {
  return apiRequest<Record<string, unknown>>("/vendors/me/coupons", {
    method: "POST",
    body,
  });
}

export async function updateCouponActive(couponId: string, isActive: boolean) {
  return apiRequest(`/vendors/me/coupons/${couponId}`, {
    method: "PATCH",
    body: { isActive },
  });
}

export async function deleteCoupon(couponId: string) {
  return apiRequest(`/vendors/me/coupons/${couponId}`, { method: "DELETE" });
}

export async function listDeliveryContacts() {
  return apiRequest<{
    data: Array<{ id: string; name: string; phone: string }>;
  }>("/vendors/me/delivery-contacts");
}

export async function createDeliveryContact(name: string, phone: string) {
  return apiRequest<{ id: string; name: string; phone: string }>(
    "/vendors/me/delivery-contacts",
    { method: "POST", body: { name, phone } },
  );
}

export async function updateDeliveryContact(
  contactId: string,
  name: string,
  phone: string,
) {
  return apiRequest<{ id: string; name: string; phone: string }>(
    `/vendors/me/delivery-contacts/${contactId}`,
    { method: "PATCH", body: { name, phone } },
  );
}

export async function deleteDeliveryContact(contactId: string) {
  return apiRequest(`/vendors/me/delivery-contacts/${contactId}`, {
    method: "DELETE",
  });
}

export async function listOrders(status?: string) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    `/vendors/me/orders${query({ status })}`,
  );
}

export async function getOrder(orderId: string) {
  return apiRequest<Record<string, unknown>>(`/vendors/me/orders/${orderId}`);
}

export async function updateOrderRider(
  orderId: string,
  riderName: string,
  riderPhone: string,
) {
  return apiRequest(`/vendors/me/orders/${orderId}/rider`, {
    method: "PATCH",
    body: { riderName, riderPhone },
  });
}

export async function acceptOrder(
  vendorId: string,
  orderId: string,
  deliveryFeeMinor?: number,
) {
  return apiRequest(`/vendors/${vendorId}/orders/${orderId}/accept`, {
    method: "POST",
    body: deliveryFeeMinor == null ? {} : { deliveryFeeMinor },
  });
}

export async function rejectOrder(
  vendorId: string,
  orderId: string,
  reason?: string,
) {
  return apiRequest(`/vendors/${vendorId}/orders/${orderId}/reject`, {
    method: "POST",
    body: reason ? { reason } : {},
  });
}

export async function updateOrderStatus(
  vendorId: string,
  orderId: string,
  toStatus: string,
) {
  return apiRequest(`/vendors/${vendorId}/orders/${orderId}/status`, {
    method: "POST",
    body: { toStatus },
  });
}

export async function assignPlatformDelivery(orderId: string) {
  return apiRequest(`/vendors/me/orders/${orderId}/delivery-assignment`, {
    method: "POST",
    headers: { "Idempotency-Key": `assign-${orderId}` },
  });
}

export async function confirmDirectUpiRefund(orderId: string) {
  return apiRequest(`/orders/${orderId}/refunds/confirm`, { method: "POST" });
}

export async function confirmPayment(
  orderId: string,
  vendorId: string,
  received: boolean,
  reason?: string,
) {
  return apiRequest(`/orders/${orderId}/payment-confirmations`, {
    method: "POST",
    body: paymentConfirmPayload({ vendorId, received, reason }),
  });
}

export async function listProducts() {
  return apiRequest<{
    data: Array<Record<string, unknown>>;
    sections: Array<Record<string, unknown>>;
  }>("/vendors/me/products");
}

export async function createProduct(body: Record<string, unknown>) {
  return apiRequest("/vendors/me/products", { method: "POST", body });
}

export async function updateProduct(
  productId: string,
  body: Record<string, unknown>,
) {
  return apiRequest(`/vendors/me/products/${productId}`, {
    method: "PATCH",
    body,
  });
}

export async function updateProductAvailability(
  productId: string,
  isAvailable: boolean,
) {
  return apiRequest(`/vendors/me/products/${productId}/availability`, {
    method: "PATCH",
    body: { isAvailable },
  });
}

export async function updateProductInventory(
  productId: string,
  body: Record<string, unknown>,
) {
  return apiRequest(`/vendors/me/products/${productId}/inventory`, {
    method: "PATCH",
    body,
  });
}

export async function deleteProduct(productId: string) {
  return apiRequest(`/vendors/me/products/${productId}`, { method: "DELETE" });
}

export async function createCatalogSection(name: string, imageUrl?: string) {
  return apiRequest<Record<string, unknown>>("/vendors/me/catalog-sections", {
    method: "POST",
    body: {
      name,
      ...(imageUrl ? { imageUrl } : {}),
    },
  });
}

export async function updateCatalogSection(
  sectionId: string,
  body: { name?: string; imageUrl?: string | null },
) {
  return apiRequest<Record<string, unknown>>(
    `/vendors/me/catalog-sections/${sectionId}`,
    {
      method: "PATCH",
      body,
    },
  );
}

export async function reorderCatalogSections(sectionIds: string[]) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/vendors/me/catalog-sections/order",
    {
      method: "PUT",
      body: { sectionIds },
    },
  );
}

export async function deleteCatalogSection(sectionId: string) {
  return apiRequest(`/vendors/me/catalog-sections/${sectionId}`, {
    method: "DELETE",
  });
}

export async function searchMasterProducts(q: string) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    `/master-products/search${query({ q })}`,
  );
}

export async function listMasterProducts(categorySlug: string, q?: string) {
  return apiRequest<{
    filters: string[];
    data: Array<Record<string, unknown>>;
  }>(`/master-products${query({ categorySlug, q })}`);
}

export async function createService(body: Record<string, unknown>) {
  return apiRequest("/vendors/me/services", { method: "POST", body });
}

export async function connectBillingBaba(externalStoreId?: string) {
  return apiRequest("/vendors/me/integrations/billing-baba/connect", {
    method: "POST",
    body: externalStoreId ? { externalStoreId } : {},
  });
}

export async function getBillingBabaStatus() {
  return apiRequest<Record<string, unknown>>(
    "/vendors/me/integrations/billing-baba",
  );
}

export async function getBillingBabaIntegrationStatus(): Promise<BillingBabaIntegrationStatus> {
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/status",
  );
  return parseIntegrationStatus(body);
}

export async function previewBillingBabaLink(input: {
  linkChallengeId?: string;
  challengeCode?: string;
}): Promise<BillingBabaLinkPreview> {
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/link/preview",
    {
      method: "POST",
      body: {
        schema_version: 1,
        ...(input.linkChallengeId
          ? { link_challenge_id: input.linkChallengeId }
          : {}),
        ...(input.challengeCode ? { challenge_code: input.challengeCode } : {}),
      },
    },
  );
  const preview = parseLinkPreview(body);
  if (
    input.challengeCode &&
    (!preview.challengeCode || preview.challengeCode.length === 0)
  ) {
    return { ...preview, challengeCode: input.challengeCode };
  }
  return preview;
}

export async function completeBillingBabaLink(input: {
  linkChallengeId: string;
  challengeCode: string;
  idempotencyKey?: string;
}): Promise<BillingBabaIntegrationStatus> {
  const key = input.idempotencyKey ?? newIdempotencyKey();
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/link/complete",
    {
      method: "POST",
      headers: { "Idempotency-Key": key },
      body: {
        schema_version: 1,
        link_challenge_id: input.linkChallengeId,
        challenge_code: input.challengeCode,
        idempotency_key: key,
      },
    },
  );
  return parseIntegrationStatus(body);
}

export async function disconnectBillingBaba(): Promise<void> {
  const key = newIdempotencyKey();
  await apiRequest("/vendors/me/integrations/billing-baba/disconnect", {
    method: "POST",
    body: {
      schema_version: 1,
      idempotency_key: key,
    },
  });
}

export async function resyncBillingBaba(): Promise<BillingBabaIntegrationStatus> {
  const key = newIdempotencyKey();
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/resync",
    {
      method: "POST",
      headers: { "Idempotency-Key": key },
      body: {
        schema_version: 1,
        idempotency_key: key,
      },
    },
  );
  return parseIntegrationStatus(body);
}

export async function reconnectBillingBaba(): Promise<BillingBabaIntegrationStatus> {
  const key = newIdempotencyKey();
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/reconnect",
    {
      method: "POST",
      headers: { "Idempotency-Key": key },
      body: {
        schema_version: 1,
        idempotency_key: key,
      },
    },
  );
  return parseIntegrationStatus(body);
}

function normalizeMutationBody(body: unknown): Record<string, unknown> {
  if (body && typeof body === "object" && "data" in body) {
    const data = (body as { data: unknown }).data;
    if (data && typeof data === "object") {
      return data as Record<string, unknown>;
    }
  }
  return (body ?? {}) as Record<string, unknown>;
}

export async function pingBillingBabaPartner(): Promise<{ ok: true }> {
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/partner/ping",
    {
      method: "POST",
      body: { schema_version: 1 },
    },
  );
  const json = normalizeMutationBody(body);
  if (json.ok === true) {
    return { ok: true };
  }
  return { ok: true };
}

export type BillingBabaEntityMapping = {
  entity_mapping_id: string;
  entity_type: string;
  billing_baba_item_id: string | null;
  nazdikwala_product_id: string | null;
  mapping_status: string;
  match_method: string | null;
  pricing?: {
    marketplace_pricing_source_override?: string | null;
    effective_marketplace_pricing_source?: string;
  };
};

export type BillingBabaReconciliationStatus = {
  integration_id: string;
  reconciliation_status: string;
  percent_complete?: number;
  counters?: { linked: number; created: number; conflicts: number };
};

export async function getBillingBabaReconciliation(): Promise<BillingBabaReconciliationStatus> {
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/reconciliation",
  );
  return normalizeMutationBody(body) as BillingBabaReconciliationStatus;
}

export async function runBillingBabaCatalogReconcile(): Promise<BillingBabaReconciliationStatus> {
  const key = newIdempotencyKey();
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/reconciliation/run",
    {
      method: "POST",
      headers: { "Idempotency-Key": key },
      body: { schema_version: 1, idempotency_key: key },
    },
  );
  return normalizeMutationBody(body) as BillingBabaReconciliationStatus;
}

export async function listBillingBabaEntityMappings(query?: {
  entity_type?: string;
  mapping_status?: string;
  cursor?: string;
  limit?: number;
}): Promise<{ data: BillingBabaEntityMapping[]; next_cursor: string | null }> {
  const params = new URLSearchParams();
  if (query?.entity_type) params.set("entity_type", query.entity_type);
  if (query?.mapping_status) params.set("mapping_status", query.mapping_status);
  if (query?.cursor) params.set("cursor", query.cursor);
  if (query?.limit) params.set("limit", String(query.limit));
  const qs = params.toString();
  const body = await apiRequest<unknown>(
    `/vendors/me/integrations/billing-baba/entity-mappings${qs ? `?${qs}` : ""}`,
  );
  const json = normalizeMutationBody(body);
  return {
    data: (json.data as BillingBabaEntityMapping[]) ?? [],
    next_cursor: (json.next_cursor as string | null) ?? null,
  };
}

export async function patchBillingBabaEntityMapping(
  entityMappingId: string,
  patch: {
    mapping_status?: string;
    pricing?: { marketplace_pricing_source_override?: "BILLING_BABA" | "NAZDIKWALA" | null };
  },
): Promise<void> {
  const key = newIdempotencyKey();
  await apiRequest(
    `/vendors/me/integrations/billing-baba/entity-mappings/${entityMappingId}`,
    {
      method: "PATCH",
      headers: { "Idempotency-Key": key },
      body: {
        schema_version: 1,
        idempotency_key: key,
        ...patch,
      },
    },
  );
}

export async function patchBillingBabaIntegrationSettings(input: {
  defaultMarketplacePricingSource?: "BILLING_BABA" | "NAZDIKWALA";
  autoMarkOutOfStockWhenZero?: boolean;
}): Promise<void> {
  const key = newIdempotencyKey();
  const body: Record<string, unknown> = {
    schema_version: 1,
    idempotency_key: key,
  };
  if (input.defaultMarketplacePricingSource !== undefined) {
    body.default_marketplace_pricing_source =
      input.defaultMarketplacePricingSource;
  }
  if (input.autoMarkOutOfStockWhenZero !== undefined) {
    body.auto_mark_out_of_stock_when_zero = input.autoMarkOutOfStockWhenZero;
  }
  await apiRequest("/vendors/me/integrations/billing-baba/settings", {
    method: "PATCH",
    headers: { "Idempotency-Key": key },
    body,
  });
}

export async function rotateBillingBabaCredentials(): Promise<{
  integrationId: string;
  graceExpiresAt: string;
  partnerSecret?: string;
}> {
  const key = newIdempotencyKey();
  const body = await apiRequest<unknown>(
    "/vendors/me/integrations/billing-baba/credentials/rotate",
    {
      method: "POST",
      headers: { "Idempotency-Key": key },
      body: {
        schema_version: 1,
        idempotency_key: key,
      },
    },
  );
  const json = normalizeMutationBody(body);
  return {
    integrationId: String(json.integration_id ?? ""),
    graceExpiresAt: String(json.grace_expires_at ?? ""),
    partnerSecret:
      typeof json.partner_secret === "string" ? json.partner_secret : undefined,
  };
}

export async function listConversations() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/vendors/me/conversations",
  );
}

export async function getConversation(conversationId: string) {
  return apiRequest<Record<string, unknown>>(
    `/vendors/me/conversations/${conversationId}`,
  );
}

export async function listMessages(conversationId: string) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    `/vendors/me/conversations/${conversationId}/messages`,
  );
}

export async function sendMessage(
  conversationId: string,
  body: string,
  mediaAssetId?: string,
) {
  return apiRequest(`/vendors/me/conversations/${conversationId}/messages`, {
    method: "POST",
    body: {
      ...(body.trim() ? { body: body.trim() } : {}),
      ...(mediaAssetId ? { mediaAssetId } : {}),
    },
  });
}

export async function markConversationRead(conversationId: string) {
  return apiRequest(`/vendors/me/conversations/${conversationId}/read`, {
    method: "POST",
  });
}

export async function listJobs() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/vendors/me/jobs",
  );
}

export async function createJob(body: Record<string, unknown>) {
  return apiRequest("/vendors/me/jobs", { method: "POST", body });
}

export async function listJobApplications(jobId: string) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    `/vendors/me/jobs/${jobId}/applications`,
  );
}

export async function updateJobApplicationStatus(
  jobId: string,
  applicationId: string,
  status: string,
) {
  return apiRequest(
    `/vendors/me/jobs/${jobId}/applications/${applicationId}/status`,
    { method: "PATCH", body: { status } },
  );
}

export async function listTableBookings() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/vendors/me/table-bookings",
  );
}

export async function listServiceBookings() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/vendors/me/service-bookings",
  );
}

export async function updateTableBookingStatus(bookingId: string, status: string) {
  return apiRequest(`/vendors/me/table-bookings/${bookingId}/status`, {
    method: "PATCH",
    body: { status },
  });
}

export async function updateServiceBookingStatus(
  bookingId: string,
  status: string,
) {
  return apiRequest(`/vendors/me/service-bookings/${bookingId}/status`, {
    method: "PATCH",
    body: { status },
  });
}

export async function listAdCampaigns() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>("/ads/campaigns");
}

export async function getAdCampaign(id: string) {
  return apiRequest<Record<string, unknown>>(`/ads/campaigns/${id}`);
}

export async function getAdCampaignAnalytics(id: string) {
  return apiRequest<Record<string, unknown>>(`/ads/campaigns/${id}/analytics`);
}

export async function createAdCampaign(body: Record<string, unknown>) {
  return apiRequest<Record<string, unknown>>("/ads/campaigns", {
    method: "POST",
    body,
  });
}

export async function pauseAdCampaign(id: string) {
  return apiRequest(`/ads/campaigns/${id}/pause`, { method: "POST" });
}

export async function resumeAdCampaign(id: string) {
  return apiRequest(`/ads/campaigns/${id}/resume`, { method: "POST" });
}

export async function getAdsWallet() {
  return apiRequest<Record<string, unknown>>("/ads/wallet");
}

export async function getAdsWalletTransactions() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/ads/wallet/transactions",
  );
}

export async function createAdsWalletTopUp(amountMinor: number) {
  return apiRequest<Record<string, unknown>>("/ads/wallet/top-ups", {
    method: "POST",
    headers: { "Idempotency-Key": `ads-topup-${amountMinor}-${Date.now().toString(16)}` },
    body: { amountMinor },
  });
}

export async function verifyAdsWalletTopUp(body: {
  razorpayOrderId: string;
  razorpayPaymentId: string;
  razorpaySignature: string;
}) {
  return apiRequest("/ads/wallet/top-ups/verify", {
    method: "POST",
    headers: { "Idempotency-Key": `verify-${body.razorpayOrderId}` },
    body,
  });
}

export async function listCategories() {
  return apiRequest<{ data?: Array<Record<string, unknown>> } | Array<Record<string, unknown>>>(
    "/categories",
  );
}

export async function enhanceVendorMedia(assetId: string, kind = "product") {
  return apiRequest<Record<string, unknown>>("/vendors/me/media/enhance", {
    method: "POST",
    body: { assetId, kind },
  });
}

export { paymentConfirmPayload };
