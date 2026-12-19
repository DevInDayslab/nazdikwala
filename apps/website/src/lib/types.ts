export type Shop = {
  id: string;
  name: string;
  category: string | null;
  vendorKind: 'SHOP' | 'SERVICE_PROVIDER' | string;
  offer: string | null;
  rating: number;
  reviewCount: number;
  distance: string;
  distanceMeters: number;
  isOpen: boolean;
  openTill: string | null;
  opensAt: string | null;
  isLateNight: boolean;
  isVerified: boolean;
  isSponsored: boolean;
  isFavorite: boolean;
  locality: string | null;
  nazdikwalaId: string | null;
  supportsDelivery: boolean;
  supportsBooking: boolean;
  completedOrdersCount: number;
  imageUrl: string | null;
  coverImageUrl: string | null;
  latitude: number | null;
  longitude: number | null;
};

export type ShopDetail = Shop & {
  coverMedia: { url?: string; type?: string }[];
  description: string | null;
  about: string | null;
  address: string | null;
  city: string | null;
  phone: string | null;
  whatsappNumber: string | null;
  operatingHours: { dayOfWeek: number; opensAt: string; closesAt: string; isClosed: boolean }[];
  deliveryFeeMinor: number;
};

export type Section = { id: string; name: string };

export type Product = {
  id: string;
  vendorId: string;
  catalogSectionId: string | null;
  catalogSectionName: string | null;
  name: string;
  subtitle: string | null;
  imageUrl: string | null;
  galleryImageUrls: string[];
  priceMinor: number;
  mrpMinor: number;
  discountPercent: number;
  quantityLabel: string | null;
  isAvailable: boolean;
  isVeg: boolean | null;
  rating: number;
  reviewCount: number;
  supportsPickup: boolean;
  supportsDelivery: boolean;
  deliveryFeeMinor: number;
  stockLeft: number | null;
};

export type ProductDetail = Product & {
  shortCode: string | null;
  description: string | null;
  returnPolicyLabel: string | null;
  information: string | null;
  highlights: { label: string; value: string }[];
  seller: {
    shopId: string;
    name: string;
    rating: number;
    locality: string | null;
    imageUrl: string | null;
    vendorKind: string;
  };
  fulfillmentOptions: { type: string; title: string; subtitle: string }[];
};

export type Service = {
  id: string;
  vendorId: string;
  catalogSectionId?: string | null;
  name: string;
  description: string | null;
  priceMinor: number;
  durationMinutes: number | null;
  imageUrl: string | null;
  isAvailable?: boolean;
};

export type Category = {
  id: string;
  name: string;
  slug: string;
  imageUrl: string | null;
  vendorKind: string;
};

export type Job = {
  id: string;
  title: string;
  description: string;
  employmentType: string;
  salaryMinMinor: number | null;
  salaryMaxMinor: number | null;
  location: string;
  vendorWhatsapp: string | null;
  vendor: { id: string; name: string; locality: string | null; imageUrl: string | null; phone: string | null };
};

export type EventItem = {
  id: string;
  title: string;
  description: string;
  venueName: string;
  address: string;
  startsAt: string;
  latitude: number | null;
  longitude: number | null;
  imageUrl: string | null;
  ticketPriceMinor: number;
};

export type Listing = {
  id: string;
  shortCode: string;
  title: string;
  description: string;
  category: string;
  condition: string;
  price: number;
  isFree: boolean;
  images: string[];
  locality: string;
  distanceKm: number | null;
  createdAt: string;
};

export type User = { id: string; name: string | null; phone: string | null; email: string | null; role: string };

export type Address = {
  id: string;
  label: string;
  addressLine: string;
  landmark: string | null;
  city: string;
  state: string | null;
  postalCode: string;
  latitude: number | null;
  longitude: number | null;
  isDefault: boolean;
};

export type OrderSummary = {
  id: string;
  orderNumber: string;
  vendorId: string;
  vendorName?: string;
  orderStatus: string;
  paymentStatus: string;
  paymentMode: 'RAZORPAY' | 'DIRECT_UPI' | 'COD';
  fulfillmentType: string;
  totalAmountMinor: number;
  createdAt: string;
  itemCount?: number;
};

export type OrderDetail = OrderSummary & {
  shopName: string;
  shopPhone: string | null;
  locality: string | null;
  bill: {
    subtotalMinor: number;
    taxAmountMinor: number;
    deliveryFeeMinor: number;
    platformFeeMinor: number;
    discountAmountMinor: number;
    totalAmountMinor: number;
  };
  items: { id: string; productId: string; name: string; quantity: number; unitPriceMinor: number; mrpMinor: number; lineTotalMinor: number; isVeg?: boolean; imageUrl: string | null }[];
  nazdikwalaId?: string | null;
  imageUrl?: string | null;
  deliveryAddress?: string | { addressLine?: string; landmark?: string | null; city?: string; postalCode?: string } | null;
  timeline: { toStatus: string; createdAt: string; reason: string | null }[];
  actions: string[];
  rating: number | null;
  riderName: string | null;
  riderPhone: string | null;
  disputes: { id: string; status: string; reason: string; createdAt: string }[];
  refunds: { id: string; amount: string; status: string; createdAt: string }[];
};
