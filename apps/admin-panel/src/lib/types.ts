export type UserRole = "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER" | "ADMIN";

export type AuthUser = {
  id: string;
  phone: string;
  email: string | null;
  name: string | null;
  profileImageUrl: string | null;
  role: UserRole;
};

export type AuthSession = {
  accessToken: string;
  refreshToken: string;
  tokenType: string;
  expiresIn: number;
  user: AuthUser;
};

export type ApiError = {
  statusCode: number;
  message: string;
};

export type PaginatedResponse<T> = {
  data: T[];
  total: number;
  limit: number;
  offset: number;
};

export type DashboardStats = {
  userCount: number;
  vendorCount: number;
  orderCount: number;
  completedOrderCount: number;
  totalRevenue: string;
  platformFees: string;
  deliveryFees: string;
  pendingVendorCount: number;
  pendingReportCount: number;
  pendingProductRequestCount: number;
  disputedOrderCount: number;
  activeAdCampaignCount: number;
  deliveryPartnerCount: number;
  activeCouponCount: number;
};

export type AdminUser = {
  id: string;
  phone: string;
  email: string | null;
  name: string | null;
  shopName: string | null;
  role: UserRole;
  isActive: boolean;
  isPremium: boolean;
  isVerified: boolean;
  createdAt: string;
};

export function adminUserDisplayName(
  user: Pick<AdminUser, "name" | "shopName" | "role">,
) {
  if (user.role === "VENDOR") {
    return user.shopName?.trim() || user.name?.trim() || "—";
  }
  return user.name?.trim() || "—";
}

export type VendorSummary = {
  id: string;
  name: string;
  phone: string | null;
  locality: string | null;
  verificationStatus: string;
  operationalStatus?: string;
  uniqueNazdikwalaId?: string;
  ratingAverage?: string | null;
  createdAt: string;
};

export type OrderSummary = {
  id: string;
  orderNumber: string;
  userId: string;
  vendorId: string;
  orderStatus: string;
  paymentStatus: string;
  paymentMode: string;
  fulfillmentType: string;
  totalAmount: string;
  platformFee: string;
  disputeDeadlineAt: string | null;
  createdAt: string;
};

export type Report = {
  id: string;
  story: {
    id: string;
    removed: boolean;
    text?: string | null;
    imageUrl?: string | null;
  } | null;
  reporterUserId: string;
  vendorId: string | null;
  productId: string | null;
  orderId: string | null;
  reportedUserId: string | null;
  reason: string;
  details: string | null;
  status: string;
  adminNotes: string | null;
  createdAt: string;
};

export type MasterProductRequest = {
  id: string;
  requestedByUserId: string;
  vendorId: string | null;
  name: string;
  description: string;
  mrpMinor: number;
  imageUrl: string | null;
  categorySlug: string | null;
  status: "PENDING" | "APPROVED" | "REJECTED";
  adminNotes: string | null;
  masterProductId: string | null;
  createdAt: string;
  reviewedAt: string | null;
};
