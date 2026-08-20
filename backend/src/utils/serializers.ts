import type { vendors, products, orders, orderItems, users, userAddresses } from "../db/schema/index.js";
import { formatDistance, haversineDistanceMeters } from "./geo.js";
import { parseNumeric, toMinorUnits } from "./money.js";

type VendorRow = typeof vendors.$inferSelect;
type ProductRow = typeof products.$inferSelect;
type OrderRow = typeof orders.$inferSelect;
type OrderItemRow = typeof orderItems.$inferSelect;
type UserRow = typeof users.$inferSelect;
type AddressRow = typeof userAddresses.$inferSelect;

export function serializeUser(user: UserRow) {
  return {
    id: user.id,
    phone: user.phone,
    email: user.email,
    name: user.name,
    profileImageUrl: user.profileImageUrl,
    role: user.role,
    gender: user.gender,
    dateOfBirth: user.dateOfBirth?.toISOString() ?? null,
    isVerified: user.isVerified,
    isPremium: user.isPremium,
    preferences: {
      orderUpdates: user.orderUpdatesEnabled,
      offersAndDeals: user.offersEnabled,
      smsAlerts: user.smsAlertsEnabled,
    },
  };
}

export function serializeAddress(address: AddressRow) {
  return {
    id: address.id,
    label: address.label,
    addressLine: address.addressLine,
    landmark: address.landmark,
    city: address.city,
    state: address.state,
    postalCode: address.postalCode,
    latitude: address.latitude ? Number(address.latitude) : null,
    longitude: address.longitude ? Number(address.longitude) : null,
    isDefault: address.isDefault,
  };
}

export function serializeVendorSummary(
  vendor: VendorRow,
  options?: { lat?: number; lng?: number; categoryName?: string },
) {
  const vendorLat = Number(vendor.latitude);
  const vendorLng = Number(vendor.longitude);
  let distanceMeters: number | null = null;
  let distanceLabel: string | null = null;

  if (options?.lat != null && options?.lng != null) {
    distanceMeters = haversineDistanceMeters(
      options.lat,
      options.lng,
      vendorLat,
      vendorLng,
    );
    distanceLabel = formatDistance(distanceMeters);
  }

  return {
    id: vendor.id,
    name: vendor.name,
    category: options?.categoryName ?? null,
    offer: vendor.offerLabel,
    rating: Number(vendor.ratingAverage),
    reviewCount: vendor.ratingCount,
    distance: distanceLabel,
    distanceMeters,
    isOpen: vendor.operationalStatus === "OPEN",
    openTill: vendor.closeTime,
    opensAt: vendor.openTime,
    isVerified: vendor.verificationStatus === "VERIFIED",
    isSponsored: vendor.isSponsored,
    locality: vendor.locality,
    nazdikwalaId: vendor.uniqueNazdikwalaId,
    supportsDelivery: vendor.supportsDelivery,
    supportsBooking: vendor.supportsBooking,
    completedOrdersCount: vendor.completedOrdersCount,
    imageUrl: vendor.imageUrl,
    coverImageUrl: vendor.coverImageUrl,
    latitude: vendorLat,
    longitude: vendorLng,
  };
}

export function serializeVendorDetail(
  vendor: VendorRow,
  options?: { lat?: number; lng?: number; categoryName?: string },
) {
  return {
    ...serializeVendorSummary(vendor, options),
    description: vendor.description,
    about: vendor.about,
    address: vendor.address,
    city: vendor.city,
    phone: vendor.phone,
    whatsappNumber: vendor.whatsappNumber,
    operationalStatus: vendor.operationalStatus,
    deliveryFeeMinor: toMinorUnits(parseNumeric(vendor.deliveryFee)),
    fastDeliverySurchargeMinor: toMinorUnits(
      parseNumeric(vendor.fastDeliverySurcharge),
    ),
    supportsFastDelivery: vendor.supportsFastDelivery,
  };
}

export function serializeProductSummary(product: ProductRow) {
  const priceMinor = toMinorUnits(parseNumeric(product.price));
  const mrpMinor = toMinorUnits(parseNumeric(product.mrp));
  const discountPercent =
    mrpMinor > 0 ? Math.round(((mrpMinor - priceMinor) / mrpMinor) * 100) : 0;

  return {
    id: product.id,
    vendorId: product.vendorId,
    name: product.name,
    subtitle: product.subtitle,
    imageUrl: product.imageUrl,
    priceMinor,
    mrpMinor,
    discountPercent,
    quantityLabel: product.quantityLabel,
    isAvailable: product.isAvailable,
    isVeg: product.isVeg,
    rating: Number(product.ratingAverage),
    reviewCount: product.reviewCount,
    supportsPickup: product.supportsPickup,
    supportsDelivery: product.supportsDelivery,
    deliveryFeeMinor: toMinorUnits(parseNumeric(product.deliveryFee)),
  };
}

export function serializeOrderSummary(order: OrderRow, vendorName?: string) {
  return {
    id: order.id,
    orderNumber: order.orderNumber,
    vendorId: order.vendorId,
    vendorName,
    orderStatus: order.orderStatus,
    paymentStatus: order.paymentStatus,
    paymentMode: order.paymentMode,
    fulfillmentType: order.fulfillmentType,
    totalAmountMinor: toMinorUnits(parseNumeric(order.totalAmount)),
    discountAmountMinor: toMinorUnits(parseNumeric(order.discountAmount)),
    createdAt: order.createdAt.toISOString(),
    expiresAt: order.expiresAt?.toISOString() ?? null,
  };
}

export function serializeOrderDetail(
  order: OrderRow,
  items: OrderItemRow[],
  vendor: VendorRow,
) {
  return {
    ...serializeOrderSummary(order, vendor.name),
    shopId: vendor.id,
    shopName: vendor.name,
    nazdikwalaId: vendor.uniqueNazdikwalaId,
    locality: vendor.locality,
    imageUrl: vendor.imageUrl,
    bill: {
      subtotalMinor: toMinorUnits(parseNumeric(order.subtotal)),
      taxAmountMinor: toMinorUnits(parseNumeric(order.taxAmount)),
      deliveryFeeMinor: toMinorUnits(parseNumeric(order.deliveryFee)),
      platformFeeMinor: toMinorUnits(parseNumeric(order.platformFee)),
      discountAmountMinor: toMinorUnits(parseNumeric(order.discountAmount)),
      totalAmountMinor: toMinorUnits(parseNumeric(order.totalAmount)),
    },
    items: items.map((item) => ({
      id: item.id,
      productId: item.productId,
      name: item.productNameSnapshot,
      quantity: item.quantity,
      unitPriceMinor: toMinorUnits(parseNumeric(item.unitPrice)),
      mrpMinor: toMinorUnits(parseNumeric(item.mrp)),
      lineTotalMinor: toMinorUnits(parseNumeric(item.lineTotal)),
      note: item.note,
      isVeg: item.isVeg === 1,
    })),
    deliveryAddress: order.deliveryAddressSnapshot,
    customerNotes: order.customerNotes,
    couponLabel: order.couponLabel,
    placedAt: order.createdAt.toISOString(),
    fastDelivery: order.fastDelivery === 1,
  };
}

export function serializeCart(
  vendor: VendorRow,
  items: Array<{
    product: ProductRow;
    quantity: number;
    unitPrice: string;
  }>,
) {
  const lines = items.map((item) => {
    const unitPriceMinor = toMinorUnits(parseNumeric(item.unitPrice));
    const mrpMinor = toMinorUnits(parseNumeric(item.product.mrp));
    return {
      productId: item.product.id,
      productName: item.product.name,
      sellerId: vendor.id,
      sellerName: vendor.name,
      unitPriceMinor,
      mrpMinor,
      quantity: item.quantity,
      lineTotalMinor: unitPriceMinor * item.quantity,
      imageUrl: item.product.imageUrl,
    };
  });

  const subtotalMinor = lines.reduce((sum, line) => sum + line.lineTotalMinor, 0);

  return {
    vendorId: vendor.id,
    vendorName: vendor.name,
    items: lines,
    subtotalMinor,
    itemCount: lines.reduce((sum, line) => sum + line.quantity, 0),
  };
}
