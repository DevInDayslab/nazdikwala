import { apiRequest, API_BASE } from "./api-client";
import { getStoredAccessToken } from "./auth-storage";
import type {
  AdminUser,
  DashboardStats,
  MasterProductRequest,
  OrderSummary,
  PaginatedResponse,
  Report,
  VendorSummary,
} from "./types";

type ListParams = Record<string, string | number | boolean | undefined>;

function buildQuery(params: ListParams) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== "") {
      search.set(key, String(value));
    }
  }
  const query = search.toString();
  return query ? `?${query}` : "";
}

export function fetchDashboard() {
  return apiRequest<DashboardStats>("/admin/dashboard");
}

export function fetchAnalytics() {
  return apiRequest<{
    metrics: DashboardStats;
    ordersByStatus: Array<{ status: string; count: number }>;
    ordersByPaymentMode: Array<{ mode: string; count: number }>;
    vendorsByVerification: Array<{ status: string; count: number }>;
    usersByRole: Array<{ role: string; count: number }>;
  }>("/admin/analytics");
}

export function fetchUsers(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<AdminUser>>(
    `/admin/users${buildQuery(params)}`,
  );
}

export function fetchUser(userId: string) {
  return apiRequest<{
    user: AdminUser;
    orderCount: number;
    recentOrders: OrderSummary[];
  }>(`/admin/users/${userId}`);
}

export function updateUserStatus(userId: string, isActive: boolean) {
  return apiRequest(`/admin/users/${userId}/status`, {
    method: "PATCH",
    body: { isActive },
  });
}

export function fetchVendors(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<VendorSummary>>(
    `/admin/vendors${buildQuery(params)}`,
  );
}

export function fetchPendingVendors() {
  return apiRequest<{ data: VendorSummary[] }>("/admin/vendors/pending");
}

export function fetchVendor(vendorId: string) {
  return apiRequest(`/admin/vendors/${vendorId}`);
}

export function fetchVendorProducts(vendorId: string) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    `/admin/vendors/${vendorId}/products`,
  );
}

export function fetchVendorOrders(vendorId: string) {
  return apiRequest<{ data: OrderSummary[] }>(
    `/admin/vendors/${vendorId}/orders`,
  );
}

export function verifyVendor(
  vendorId: string,
  status: "VERIFIED" | "REJECTED" | "SUSPENDED",
  notes?: string,
) {
  return apiRequest(`/admin/vendors/${vendorId}/verification`, {
    method: "POST",
    body: { status, notes },
  });
}

export function updateVendorOperationalStatus(
  vendorId: string,
  operationalStatus: "OPEN" | "CLOSED" | "BUSY",
) {
  return apiRequest(`/admin/vendors/${vendorId}/status`, {
    method: "PATCH",
    body: { operationalStatus },
  });
}

export function fetchOrders(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<OrderSummary>>(
    `/admin/orders${buildQuery(params)}`,
  );
}

export function fetchOrder(orderId: string) {
  return apiRequest(`/admin/orders/${orderId}`);
}

export function fetchDisputedOrders() {
  return apiRequest<{ data: OrderSummary[] }>("/admin/orders/disputed");
}

export function resolveDispute(
  orderId: string,
  resolution: "confirm_payment" | "cancel_order",
  notes?: string,
) {
  return apiRequest(`/admin/orders/${orderId}/dispute/resolve`, {
    method: "POST",
    body: { resolution, notes },
  });
}

export function fetchPayments(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/payments${buildQuery(params)}`,
  );
}

export function fetchRefunds(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/refunds${buildQuery(params)}`,
  );
}

export function fetchDeliveryPartners(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/delivery-partners${buildQuery(params)}`,
  );
}

export function fetchDeliveryPartner(partnerId: string) {
  return apiRequest(`/admin/delivery-partners/${partnerId}`);
}

export function verifyDeliveryPartner(
  partnerId: string,
  verificationStatus: "VERIFIED" | "REJECTED" | "SUSPENDED",
) {
  return apiRequest(`/admin/delivery-partners/${partnerId}/verification`, {
    method: "POST",
    body: { verificationStatus },
  });
}

export function fetchAdCampaigns(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/ad-campaigns${buildQuery(params)}`,
  );
}

export function fetchAdCampaign(id: string) {
  return apiRequest(`/admin/ad-campaigns/${id}`);
}

export function reviewAdCampaign(
  id: string,
  action: "APPROVE" | "REJECT",
  reason?: string,
) {
  return apiRequest(`/admin/ad-campaigns/${id}/review`, {
    method: "POST",
    body: { action, reason },
  });
}

export function fetchCoupons(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/coupons${buildQuery(params)}`,
  );
}

export function createPlatformCoupon(body: Record<string, unknown>) {
  return apiRequest("/admin/coupons", { method: "POST", body });
}

export function updateCouponStatus(couponId: string, isActive: boolean) {
  return apiRequest(`/admin/coupons/${couponId}`, {
    method: "PATCH",
    body: { isActive },
  });
}

export type HomeBanner = {
  id: string;
  title: string;
  imageUrl: string;
  backgroundColor: string;
  link: string | null;
  sortOrder: number;
  isActive: boolean;
};

export function fetchHomeBanners() {
  return apiRequest<{ data: HomeBanner[] }>("/admin/home-banners");
}

export function createHomeBanner(body: Omit<HomeBanner, "id">) {
  return apiRequest("/admin/home-banners", { method: "POST", body });
}

export function updateHomeBanner(id: string, body: Partial<HomeBanner>) {
  return apiRequest(`/admin/home-banners/${id}`, { method: "PATCH", body });
}

export function deleteHomeBanner(id: string) {
  return apiRequest(`/admin/home-banners/${id}`, { method: "DELETE" });
}

export function fetchCategories() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/admin/categories",
  );
}

export function createCategory(body: {
  name: string;
  vendorKind?: "SHOP" | "SERVICE_PROVIDER";
  icon?: string;
  imageUrl?: string;
}) {
  return apiRequest<Record<string, unknown>>("/admin/categories", {
    method: "POST",
    body,
  });
}

export function updateCategory(
  categoryId: string,
  body: {
    name?: string;
    vendorKind?: "SHOP" | "SERVICE_PROVIDER";
    icon?: string | null;
    imageUrl?: string | null;
    isActive?: boolean;
  },
) {
  return apiRequest<Record<string, unknown>>(`/admin/categories/${categoryId}`, {
    method: "PATCH",
    body,
  });
}

export function deleteCategory(categoryId: string) {
  return apiRequest(`/admin/categories/${categoryId}`, { method: "DELETE" });
}

export function fetchMasterProducts(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/master-products${buildQuery(params)}`,
  );
}

type MasterProductBody = {
  name?: string;
  categorySlug?: string;
  brand?: string | null;
  section?: string | null;
  kind?: "product" | "dish" | "service";
  suggestedMrpMinor?: number | null;
  quantityLabel?: string | null;
  isVeg?: boolean | null;
  description?: string | null;
  imageUrl?: string | null;
  isActive?: boolean;
};

export function createMasterProduct(
  body: MasterProductBody & { name: string; categorySlug: string },
) {
  return apiRequest<Record<string, unknown>>("/admin/master-products", {
    method: "POST",
    body,
  });
}

export function updateMasterProduct(productId: string, body: MasterProductBody) {
  return apiRequest<Record<string, unknown>>(
    `/admin/master-products/${productId}`,
    { method: "PATCH", body },
  );
}

export function deleteMasterProduct(productId: string) {
  return apiRequest(`/admin/master-products/${productId}`, { method: "DELETE" });
}

export async function uploadCatalogueImage(file: File) {
  const buffer = await file.arrayBuffer();
  const contentType = file.type || "image/jpeg";
  const intent = await apiRequest<{ assetId?: string; uploadUrl?: string }>(
    "/media/upload-intents",
    {
      method: "POST",
      body: {
        purpose: "product_image",
        contentType,
        byteSize: buffer.byteLength,
      },
    },
  );
  const uploadPath = intent.uploadUrl ?? "";
  if (!uploadPath) {
    throw new Error("Upload URL missing from media intent");
  }
  const origin = API_BASE.replace(/\/v1\/?$/, "");
  const uploadUrl = uploadPath.startsWith("http")
    ? uploadPath
    : `${origin}${uploadPath.startsWith("/") ? "" : "/"}${uploadPath}`;
  const token = getStoredAccessToken();
  const response = await fetch(uploadUrl, {
    method: "PUT",
    headers: {
      "Content-Type": contentType,
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: buffer,
  });
  if (!response.ok) {
    throw new Error("Could not upload image");
  }
  let uploaded: { url?: string } = {};
  const contentTypeHeader = response.headers.get("content-type");
  if (contentTypeHeader?.includes("application/json")) {
    uploaded = (await response.json()) as { url?: string };
  }
  return uploaded.url ?? `/v1/media/${intent.assetId}/content`;
}

const MEDIA_ID_RE =
  /\/v1\/media\/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})(?:\/content)?/i;

export function mediaAssetIdFromUrl(url: string | null | undefined) {
  if (!url) return null;
  return MEDIA_ID_RE.exec(url.trim())?.[1] ?? null;
}

export async function deleteCatalogueImage(url: string | null | undefined) {
  const assetId = mediaAssetIdFromUrl(url);
  if (!assetId) return;
  try {
    await apiRequest(`/media/${assetId}`, { method: "DELETE" });
  } catch {
    // Unused-delete is best-effort; the catalogue row may already be saved.
  }
}

export function fetchMasterProductRequests(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<MasterProductRequest>>(
    `/admin/master-product-requests${buildQuery(params)}`,
  );
}

export function reviewMasterProductRequest(
  requestId: string,
  status: "APPROVED" | "REJECTED",
  adminNotes?: string,
) {
  return apiRequest(`/admin/master-product-requests/${requestId}/review`, {
    method: "POST",
    body: { status, adminNotes },
  });
}

export function fetchCustomListings(
  params: ListParams & { kind?: "product" | "service" } = {},
) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/custom-listings${buildQuery(params)}`,
  );
}

export function reviewCustomListing(
  listingId: string,
  action: "clear" | "add_to_master",
  kind: "product" | "service" = "product",
) {
  return apiRequest(`/admin/custom-listings/${listingId}/review`, {
    method: "POST",
    body: { action, kind },
  });
}

export function fetchJobs(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/jobs${buildQuery(params)}`,
  );
}

export function fetchServices(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/services${buildQuery(params)}`,
  );
}

export function fetchTableBookings(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/table-bookings${buildQuery(params)}`,
  );
}

export function fetchEvents(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/events${buildQuery(params)}`,
  );
}

export function fetchNotifications(limit = 50) {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    `/admin/notifications?limit=${limit}`,
  );
}

export function broadcastNotification(body: {
  type?: "SYSTEM" | "PROMOTION";
  userId?: string;
  role?: string;
  title: string;
  body: string;
}) {
  return apiRequest<{ sent: number }>("/admin/notifications/broadcast", {
    method: "POST",
    body,
  });
}

export function fetchReports(status?: string) {
  const query = status ? `?status=${status}` : "";
  return apiRequest<{ data: Report[] }>(`/admin/reports${query}`);
}

export function resolveReport(
  reportId: string,
  status: "REVIEWING" | "RESOLVED" | "DISMISSED",
  adminNotes?: string,
) {
  return apiRequest(`/admin/reports/${reportId}/resolve`, {
    method: "POST",
    body: { status, adminNotes },
  });
}

export function removeStory(storyId: string) {
  return apiRequest(`/admin/stories/${storyId}`, { method: "DELETE" });
}

export function fetchSettings() {
  return apiRequest<{
    apiEnv: string;
    features: Record<string, boolean>;
    blockedCapabilities: string[];
    notes: string[];
  }>("/admin/settings");
}
