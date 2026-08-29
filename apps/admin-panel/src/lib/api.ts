export const API_BASE =
  process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8080/v1";

export class ApiError extends Error {
  constructor(
    message: string,
    public status: number,
    public payload?: unknown,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

export type ListResponse<T> = {
  data: T[];
  total?: number;
  nextCursor?: string | null;
};

async function parseResponse<T>(response: Response): Promise<T> {
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message =
      (payload as { message?: string }).message ??
      (payload as { error?: string }).error ??
      `Request failed (${response.status})`;
    throw new ApiError(message, response.status, payload);
  }
  return payload as T;
}

export function createApiClient(getToken: () => string | null) {
  async function request<T>(
    path: string,
    options: RequestInit = {},
  ): Promise<T> {
    const token = getToken();
    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      ...(options.headers as Record<string, string> | undefined),
    };
    if (token) {
      headers.Authorization = `Bearer ${token}`;
    }
    const response = await fetch(`${API_BASE}${path}`, {
      ...options,
      headers,
    });
    return parseResponse<T>(response);
  }

  return {
    login: (accessToken: string, phone: string) =>
      request<{
        accessToken: string;
        refreshToken: string;
        user: { id: string; name: string | null; phone: string; role: string };
      }>("/admin/auth/login", {
        method: "POST",
        body: JSON.stringify({ access_token: accessToken, phone }),
      }),

    loginWithPassword: (phone: string, password: string) =>
      request<{
        accessToken: string;
        refreshToken: string;
        user: { id: string; name: string | null; phone: string; role: string };
      }>("/admin/auth/password-login", {
        method: "POST",
        body: JSON.stringify({ phone, password }),
      }),

    getDashboard: () => request<DashboardStats>("/admin/dashboard"),

    listUsers: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<UserRow>>(
        `/admin/users?${toQuery(params)}`,
      ),

    getUser: (userId: string) => request<UserDetail>(`/admin/users/${userId}`),

    setUserActive: (userId: string, isActive: boolean) =>
      request(`/admin/users/${userId}/block`, {
        method: "POST",
        body: JSON.stringify({ isActive }),
      }),

    listVendors: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<VendorRow>>(
        `/admin/vendors?${toQuery(params)}`,
      ),

    listPendingVendors: () =>
      request<{ data: VendorRow[] }>("/admin/vendors/pending"),

    getVendor: (vendorId: string) =>
      request<VendorDetail>(`/admin/vendors/${vendorId}`),

    updateVendorVerification: (
      vendorId: string,
      status: "VERIFIED" | "REJECTED" | "SUSPENDED",
      notes?: string,
    ) =>
      request(`/admin/vendors/${vendorId}/verification`, {
        method: "POST",
        body: JSON.stringify({ status, notes }),
      }),

    listDeliveryPartners: (
      params: Record<string, string | number | undefined>,
    ) =>
      request<ListResponse<DeliveryPartnerRow>>(
        `/admin/delivery-partners?${toQuery(params)}`,
      ),

    getDeliveryPartner: (partnerId: string) =>
      request<DeliveryPartnerDetail>(
        `/admin/delivery-partners/${partnerId}`,
      ),

    updateDeliveryPartner: (
      partnerId: string,
      body: Record<string, unknown>,
    ) =>
      request(`/admin/delivery-partners/${partnerId}`, {
        method: "PATCH",
        body: JSON.stringify(body),
      }),

    listOrders: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<OrderRow>>(`/admin/orders?${toQuery(params)}`),

    getOrder: (orderId: string) =>
      request<OrderDetail>(`/admin/orders/${orderId}`),

    listDisputedOrders: () =>
      request<{ data: OrderRow[] }>("/admin/orders/disputed"),

    resolveDispute: (
      orderId: string,
      resolution: "confirm_payment" | "cancel_order",
      notes?: string,
    ) =>
      request(`/admin/orders/${orderId}/dispute/resolve`, {
        method: "POST",
        body: JSON.stringify({ resolution, notes }),
      }),

    initiateRefund: (orderId: string, reason?: string) =>
      request(`/admin/orders/${orderId}/refund`, {
        method: "POST",
        body: JSON.stringify({ reason }),
      }),

    listPayments: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<PaymentRow>>(
        `/admin/payments?${toQuery(params)}`,
      ),

    listPaymentEvents: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<PaymentEventRow>>(
        `/admin/payments/events?${toQuery(params)}`,
      ),

    listRefunds: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<RefundRow>>(`/admin/refunds?${toQuery(params)}`),

    listReports: (status?: string) =>
      request<{ data: ReportRow[] }>(
        `/admin/reports${status ? `?status=${status}` : ""}`,
      ),

    resolveReport: (
      reportId: string,
      status: "REVIEWING" | "RESOLVED" | "DISMISSED",
      adminNotes?: string,
    ) =>
      request(`/admin/reports/${reportId}/resolve`, {
        method: "POST",
        body: JSON.stringify({ status, adminNotes }),
      }),

    listAdCampaigns: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<AdCampaignRow>>(
        `/admin/ads/campaigns?${toQuery(params)}`,
      ),

    updateAdCampaignStatus: (
      campaignId: string,
      status: string,
    ) =>
      request(`/admin/ads/campaigns/${campaignId}/status`, {
        method: "POST",
        body: JSON.stringify({ status }),
      }),

    listCoupons: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<CouponRow>>(`/admin/coupons?${toQuery(params)}`),

    createCoupon: (body: Record<string, unknown>) =>
      request("/admin/coupons", {
        method: "POST",
        body: JSON.stringify(body),
      }),

    setCouponActive: (couponId: string, isActive: boolean) =>
      request(`/admin/coupons/${couponId}/active`, {
        method: "POST",
        body: JSON.stringify({ isActive }),
      }),

    listMasterProducts: (
      params: Record<string, string | number | undefined>,
    ) =>
      request<ListResponse<MasterProductRow>>(
        `/admin/master-products?${toQuery(params)}`,
      ),

    upsertMasterProduct: (body: Record<string, unknown>) =>
      request("/admin/master-products", {
        method: "POST",
        body: JSON.stringify(body),
      }),

    listCategories: () =>
      request<{ data: CategoryRow[] }>("/admin/categories"),

    upsertCategory: (body: Record<string, unknown>) =>
      request("/admin/categories", {
        method: "POST",
        body: JSON.stringify(body),
      }),

    listJobs: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<JobRow>>(`/admin/jobs?${toQuery(params)}`),

    updateJobStatus: (jobId: string, status: string) =>
      request(`/admin/jobs/${jobId}/status`, {
        method: "POST",
        body: JSON.stringify({ status }),
      }),

    listServices: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<ServiceRow>>(
        `/admin/services?${toQuery(params)}`,
      ),

    listWhatsAppEvents: (
      params: Record<string, string | number | undefined>,
    ) =>
      request<ListResponse<WhatsAppEventRow>>(
        `/admin/whatsapp/events?${toQuery(params)}`,
      ),

    listSettings: () =>
      request<{ data: SettingRow[] }>("/admin/settings"),

    updateSetting: (key: string, value: unknown, description?: string) =>
      request(`/admin/settings/${encodeURIComponent(key)}`, {
        method: "PUT",
        body: JSON.stringify({ value, description }),
      }),

    listAuditLogs: (params: Record<string, string | number | undefined>) =>
      request<ListResponse<AuditLogRow>>(
        `/admin/audit-logs?${toQuery(params)}`,
      ),

    getNotificationStats: () =>
      request<NotificationStats>("/admin/notifications/stats"),

    listNotificationCampaigns: (
      params: Record<string, string | number | undefined>,
    ) =>
      request<ListResponse<NotificationCampaignRow>>(
        `/admin/notifications/campaigns?${toQuery(params)}`,
      ),

    sendNotification: (body: Record<string, unknown>) =>
      request("/admin/notifications/send", {
        method: "POST",
        body: JSON.stringify(body),
      }),
  };
}

function toQuery(params: Record<string, string | number | undefined>) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== "") {
      search.set(key, String(value));
    }
  }
  return search.toString();
}

export type DashboardStats = {
  totalUsers: number;
  totalVendors: number;
  totalDeliveryPartners: number;
  totalOrders: number;
  pendingVendorCount: number;
  pendingReportCount: number;
  disputedPaymentCount: number;
  activeAdCampaignCount: number;
  gmvTotal: string;
  ordersLast7Days: number;
  notificationCampaignCount?: number;
  notificationSentCount?: number;
  notificationFailedCount?: number;
};

export type UserRow = {
  id: string;
  phone: string;
  name: string | null;
  role: string;
  isActive: boolean;
  isPremium: boolean;
  createdAt: string;
};

export type UserDetail = UserRow & {
  recentOrders: Array<{
    id: string;
    orderNumber: string;
    orderStatus: string;
    total: string;
    createdAt: string;
  }>;
  reportsFiled: number;
};

export type VendorRow = {
  id: string;
  name: string;
  phone: string | null;
  locality: string | null;
  verificationStatus: string;
  operationalStatus: string;
  uniqueNazdikwalaId: string;
  ratingAverage: string;
  completedOrdersCount: number;
  isSponsored: boolean;
  createdAt: string;
};

export type VendorDetail = VendorRow & {
  description: string | null;
  address: string | null;
  paymentProfile: {
    upiId: string | null;
    paymentFlow: string;
  } | null;
  productCount: number;
  recentOrders: Array<{
    id: string;
    orderNumber: string;
    orderStatus: string;
    total: string;
    createdAt: string;
  }>;
};

export type DeliveryPartnerRow = {
  id: string;
  userId: string;
  name: string | null;
  phone: string;
  vehicleType: string | null;
  verificationStatus: string;
  availabilityStatus: string;
  cashInHand: string;
  cashLimit: string;
  createdAt: string;
};

export type DeliveryPartnerDetail = DeliveryPartnerRow & {
  deliveries: Array<{
    id: string;
    orderNumber: string;
    status: string;
    orderTotal: string;
    createdAt: string;
  }>;
};

export type OrderRow = {
  id: string;
  orderNumber: string;
  userId: string;
  vendorId: string;
  orderStatus: string;
  paymentStatus: string;
  paymentMode: string;
  total: string;
  createdAt: string;
};

export type OrderDetail = OrderRow & {
  subtotal: string;
  deliveryFee: string;
  fulfillmentType: string;
  items: Array<{
    id: string;
    productName: string;
    quantity: number;
    unitPrice: string;
    lineTotal: string;
  }>;
  statusHistory: Array<{
    fromStatus: string | null;
    toStatus: string;
    reason: string | null;
    createdAt: string;
  }>;
  payment: {
    id: string;
    status: string;
    provider: string;
  } | null;
  vendor: { id: string; name: string; phone: string | null } | null;
  customer: { id: string; name: string | null; phone: string } | null;
  delivery: {
    id: string;
    status: string;
    deliveryPartnerId: string | null;
  } | null;
};

export type PaymentRow = {
  id: string;
  orderId: string;
  orderNumber: string;
  orderStatus: string;
  paymentMode: string;
  status: string;
  provider: string;
  amount: string;
  createdAt: string;
};

export type PaymentEventRow = {
  id: string;
  externalId: string;
  provider: string;
  eventType: string;
  orderId: string | null;
  createdAt: string;
};

export type RefundRow = {
  id: string;
  orderId: string;
  orderNumber: string;
  amount: string;
  status: string;
  provider: string;
  reason: string | null;
  createdAt: string;
};

export type ReportRow = {
  id: string;
  reporterUserId: string;
  vendorId: string | null;
  productId: string | null;
  orderId: string | null;
  reason: string;
  details: string | null;
  status: string;
  adminNotes: string | null;
  createdAt: string;
};

export type AdCampaignRow = {
  id: string;
  vendorId: string;
  vendorName: string;
  name: string;
  status: string;
  budgetMinor: number;
  spentMinor: number;
  bidAmountMinor: number;
  startsAt: string;
  endsAt: string | null;
  analytics: { impressions: number; clicks: number };
};

export type CouponRow = {
  id: string;
  code: string;
  fundingSource: string;
  discountType: string;
  discountValue: string;
  vendorName: string | null;
  isActive: boolean;
  usageLimit: number | null;
  redemptionCount: number;
  expiresAt: string | null;
};

export type MasterProductRow = {
  id: string;
  name: string;
  brand: string | null;
  categorySlug: string | null;
  barcode: string | null;
  suggestedMrp: string | null;
  isActive: boolean;
  imageUrl: string | null;
};

export type CategoryRow = {
  id: string;
  name: string;
  slug: string;
  description: string | null;
  vendorKind: string;
  parentId: string | null;
  isActive: boolean;
};

export type JobRow = {
  id: string;
  title: string;
  vendorName: string;
  status: string;
  location: string | null;
  salaryMin: string | null;
  salaryMax: string | null;
  isBoosted: boolean;
  createdAt: string;
};

export type ServiceRow = {
  id: string;
  name: string;
  vendorName: string;
  price: string;
  isAvailable: boolean;
  isActive: boolean;
};

export type WhatsAppEventRow = {
  id: string;
  externalId: string | null;
  eventType: string;
  orderId: string | null;
  vendorId: string | null;
  processedAt: string | null;
  createdAt: string;
};

export type SettingRow = {
  key: string;
  value: unknown;
  description: string;
  updatedAt: string | null;
};

export type AuditLogRow = {
  id: string;
  action: string;
  entityType: string;
  entityId: string | null;
  beforeValue: unknown;
  afterValue: unknown;
  adminName: string | null;
  adminPhone: string | null;
  createdAt: string;
};

export type NotificationStats = {
  totalCampaigns: number;
  totalRecipients: number;
  totalSent: number;
  totalFailed: number;
};

export type NotificationCampaignRow = {
  id: string;
  title: string;
  body: string;
  type: string;
  targetType: string;
  status: string;
  recipientCount: number;
  sentCount: number;
  failedCount: number;
  createdAt: string;
};
