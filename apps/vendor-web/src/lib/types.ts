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
  tokenType?: string;
  expiresIn?: number;
  user: AuthUser;
};

export type ApiError = {
  statusCode: number;
  message: string;
  code?: string;
};

export type VendorOperatingHour = {
  dayOfWeek: number;
  opensAt: string;
  closesAt: string;
  isClosed: boolean;
};

export type VendorPaymentProfile = {
  paymentFlow?: string | null;
  upiId?: string | null;
  upiQrUrl?: string | null;
};

export type VendorProfile = {
  id: string;
  name: string;
  nazdikwalaId?: string | null;
  category?: string | null;
  description?: string | null;
  address?: string | null;
  locality?: string | null;
  phone?: string | null;
  coverImageUrl?: string | null;
  imageUrl?: string | null;
  isVerified?: boolean;
  verificationStatus?: string | null;
  operationalStatus?: string | null;
  isOpen?: boolean;
  isLateNight?: boolean;
  supportsDelivery?: boolean;
  supportsBooking?: boolean;
  deliveryFeeMinor?: number;
  operatingHours?: VendorOperatingHour[];
  paymentProfile?: VendorPaymentProfile | null;
  orderPopupAlertsEnabled?: boolean;
  orderInboxNotificationsEnabled?: boolean;
};

export type VendorHomeDestination = "/onboarding" | "/pending" | "/";
