import { apiRequest } from "./api-client";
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

export function fetchCategories() {
  return apiRequest<{ data: Array<Record<string, unknown>> }>(
    "/admin/categories",
  );
}

export function fetchMasterProducts(params: ListParams = {}) {
  return apiRequest<PaginatedResponse<Record<string, unknown>>>(
    `/admin/master-products${buildQuery(params)}`,
  );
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

export function fetchSettings() {
  return apiRequest<{
    apiEnv: string;
    features: Record<string, boolean>;
    blockedCapabilities: string[];
    notes: string[];
  }>("/admin/settings");
}
