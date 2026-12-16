import type { vendors, products, orders, orderItems, users, userAddresses, coupons } from "../db/schema/index.js";
import type { catalogSections, inventory, productPriceHistory, services } from "../db/schema/index.js";
import { formatDistance, haversineDistanceMeters } from "./geo.js";
import { toPublicMediaUrl } from "./media-url.js";
import { parseNumeric, toMinorUnits } from "./money.js";
import { isVendorOpenForCustomersNow } from "./operating-hours.js";

type VendorRow = typeof vendors.$inferSelect;
type ProductRow = typeof products.$inferSelect;
type InventoryRow = typeof inventory.$inferSelect;
type PriceHistoryRow = typeof productPriceHistory.$inferSelect;
type CatalogSectionRow = typeof catalogSections.$inferSelect;
type ServiceRow = typeof services.$inferSelect;
type OrderRow = typeof orders.$inferSelect;
type OrderItemRow = typeof orderItems.$inferSelect;
type UserRow = typeof users.$inferSelect;
type AddressRow = typeof userAddresses.$inferSelect;
type CouponRow = typeof coupons.$inferSelect;

export function serializeUser(user: UserRow) {
  return {
    id: user.id,
    phone: user.phone,
    email: user.email,
    name: user.name,
    profileImageUrl: toPublicMediaUrl(user.profileImageUrl),
    role: user.role,
    gender: user.gender,
    dateOfBirth: user.dateOfBirth?.toISOString() ?? null,
    isVerified: user.isVerified,
    isPremium: user.isPremium,
    ordersCount: user.ordersCount ?? 0,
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

function parseCoord(value: unknown): number | null {
  if (value == null || value === "") return null;
  const numeric = Number(value);
  return Number.isFinite(numeric) ? numeric : null;
}

/** Haversine from shop coords to the customer's delivery address. */
export function serializeShopCustomerDistance(
  vendor: { latitude: unknown; longitude: unknown },
  address?: { latitude?: unknown; longitude?: unknown } | null,
): { distanceMeters: number; distance: string } | null {
  const vendorLat = parseCoord(vendor.latitude);
  const vendorLng = parseCoord(vendor.longitude);
  const addressLat = parseCoord(address?.latitude);
  const addressLng = parseCoord(address?.longitude);
  if (
    vendorLat == null ||
    vendorLng == null ||
    addressLat == null ||
    addressLng == null
  ) {
    return null;
  }
  const distanceMeters = haversineDistanceMeters(
    vendorLat,
    vendorLng,
    addressLat,
    addressLng,
  );
  return { distanceMeters, distance: formatDistance(distanceMeters) };
}

export function serializeVendorSummary(
  vendor: VendorRow,
  options?: {
    lat?: number;
    lng?: number;
    categoryName?: string;
    isOpenNow?: boolean;
    isFavorite?: boolean;
  },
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
    vendorKind: vendor.vendorKind,
    offer: vendor.offerLabel,
    rating: Number(vendor.ratingAverage),
    reviewCount: vendor.ratingCount,
    distance: distanceLabel,
    distanceMeters,
    isOpen:
      options?.isOpenNow ??
      isVendorOpenForCustomersNow(vendor.operationalStatus, [], {
        openTime: vendor.openTime,
        closeTime: vendor.closeTime,
      }),
    operationalStatus: vendor.operationalStatus,
    openTill: vendor.closeTime,
    opensAt: vendor.openTime,
    isLateNight: vendor.isLateNight,
    isVerified: vendor.verificationStatus === "VERIFIED",
    isSponsored: vendor.isSponsored,
    isFavorite: options?.isFavorite ?? false,
    locality: vendor.locality,
    nazdikwalaId: vendor.uniqueNazdikwalaId,
    supportsDelivery: vendor.supportsDelivery,
    supportsBooking: vendor.supportsBooking,
    completedOrdersCount: vendor.completedOrdersCount,
    imageUrl: toPublicMediaUrl(vendor.imageUrl),
    coverImageUrl: toPublicMediaUrl(vendor.coverImageUrl),
    latitude: vendorLat,
    longitude: vendorLng,
  };
}

export function serializeVendorDetail(
  vendor: VendorRow,
  options?: {
    lat?: number;
    lng?: number;
    categoryName?: string;
    isOpenNow?: boolean;
    operatingHours?: Array<{
      dayOfWeek: number;
      opensAt: string;
      closesAt: string;
      isClosed: boolean;
    }>;
  },
) {
  return {
    ...serializeVendorSummary(vendor, options),
    coverMedia: (vendor.coverMedia ?? []).map((m) => ({
      type: m.type,
      url: toPublicMediaUrl(m.url) ?? m.url,
    })),
    description: vendor.description,
    about: vendor.about,
    address: vendor.address,
    city: vendor.city,
    phone: vendor.phone,
    whatsappNumber: vendor.whatsappNumber,
    operationalStatus: vendor.operationalStatus,
    operatingHours: options?.operatingHours ?? [],
    deliveryFeeMinor: toMinorUnits(parseNumeric(vendor.deliveryFee)),
    fastDeliverySurchargeMinor: toMinorUnits(
      parseNumeric(vendor.fastDeliverySurcharge),
    ),
    supportsFastDelivery: vendor.supportsFastDelivery,
  };
}

export function serializeProductSummary(
  product: ProductRow,
  options?: {
    inventory?: InventoryRow | null;
    sectionId?: string | null;
    sectionName?: string | null;
  },
) {
  const priceMinor = toMinorUnits(parseNumeric(product.price));
  const mrpMinor = toMinorUnits(parseNumeric(product.mrp));
  const discountPercent =
    mrpMinor > 0 ? Math.round(((mrpMinor - priceMinor) / mrpMinor) * 100) : 0;

  const bbStockRaw = options?.inventory?.availableToSellQuantity;
  const bbStock =
    bbStockRaw != null && bbStockRaw !== "" ? Number(bbStockRaw) : null;
  const stockQuantity =
    bbStock != null && Number.isFinite(bbStock)
      ? Math.max(0, Math.floor(bbStock))
      : (options?.inventory?.quantity ?? null);
  const isAvailable =
    product.isAvailable &&
    (options?.inventory?.isAvailable ?? true) &&
    (bbStock != null && Number.isFinite(bbStock)
      ? bbStock > 0
      : stockQuantity == null || stockQuantity > 0);

  return {
    id: product.id,
    vendorId: product.vendorId,
    catalogSectionId: options?.sectionId ?? product.catalogSectionId,
    catalogSectionName: options?.sectionName ?? null,
    name: product.name,
    subtitle: product.subtitle,
    imageUrl: toPublicMediaUrl(product.imageUrl),
    galleryImageUrls: (product.galleryUrls ?? [])
      .map((url) => toPublicMediaUrl(url))
      .filter((url): url is string => Boolean(url)),
    priceMinor,
    mrpMinor,
    discountPercent,
    quantityLabel: product.quantityLabel,
    isAvailable,
    isVeg: product.isVeg,
    rating: Number(product.ratingAverage),
    reviewCount: product.reviewCount,
    supportsPickup: product.supportsPickup,
    supportsDelivery: product.supportsDelivery,
    deliveryFeeMinor: toMinorUnits(parseNumeric(product.deliveryFee)),
    stockQuantity,
    stockLeft: stockQuantity,
    masterProductId: product.masterProductId,
    needsReview: product.needsReview,
    requiresPreparation: product.requiresPreparation,
    createdAt: product.createdAt.toISOString(),
  };
}

export function serializeProductCatalogItem(
  product: ProductRow,
  inventoryRow?: InventoryRow | null,
) {
  return serializeProductSummary(product, { inventory: inventoryRow });
}

export function serializeCatalogSection(section: CatalogSectionRow) {
  return {
    id: section.id,
    name: section.name,
    slug: section.slug,
    description: section.description,
    imageUrl: section.imageUrl,
    sortOrder: section.sortOrder,
  };
}

export function serializeServiceSummary(service: ServiceRow) {
  return {
    id: service.id,
    vendorId: service.vendorId,
    catalogSectionId: service.catalogSectionId,
    name: service.name,
    description: service.description,
    priceMinor: toMinorUnits(parseNumeric(service.price)),
    durationMinutes: service.durationMinutes,
    imageUrl: service.imageUrl,
    isAvailable: service.isAvailable,
    needsReview: service.needsReview,
    sortOrder: service.sortOrder,
  };
}

/** Product/checkout option copy. Quote no rupee amount — fee depends on distance. */
export function deliveryFulfillmentSubtitle(deliveryFee: number): string {
  return deliveryFee > 0
    ? "Delivery charges will be applied according to the distance"
    : "No delivery charges";
}

export function serializeProductDetail(input: {
  product: ProductRow;
  inventory?: InventoryRow | null;
  vendor: VendorRow;
  highlights: Array<{ label: string; value: string }>;
  priceHistory: PriceHistoryRow[];
  nearbySellers?: Array<{
    productId: string;
    vendorId: string;
    vendorName: string;
    priceMinor: number;
    mrpMinor: number;
    distanceMeters: number;
  }>;
  sectionName?: string | null;
}) {
  const summary = serializeProductSummary(input.product, {
    inventory: input.inventory,
    sectionName: input.sectionName,
  });

  return {
    shortCode: input.product.shortCode,
    ...summary,
    description: input.product.description,
    galleryImageUrls: input.product.galleryUrls ?? [],
    returnPolicyLabel: input.product.returnPolicyLabel,
    information: input.product.information,
    highlights: input.highlights.map((h) => ({
      label: h.label,
      value: h.value,
    })),
    priceHistory: input.priceHistory.map((entry) => ({
      priceMinor: toMinorUnits(parseNumeric(entry.price)),
      mrpMinor: toMinorUnits(parseNumeric(entry.mrp)),
      effectiveFrom: entry.effectiveFrom.toISOString(),
      effectiveTo: entry.effectiveTo?.toISOString() ?? null,
    })),
    nearbySellers: (input.nearbySellers ?? []).map((seller) => ({
      productId: seller.productId,
      vendorId: seller.vendorId,
      vendorName: seller.vendorName,
      priceMinor: seller.priceMinor,
      mrpMinor: seller.mrpMinor,
      distanceMeters: Math.round(seller.distanceMeters),
    })),
    seller: {
      shopId: input.vendor.id,
      name: input.vendor.name,
      rating: Number(input.vendor.ratingAverage),
      locality: input.vendor.locality,
      imageUrl: toPublicMediaUrl(input.vendor.imageUrl),
      vendorKind: input.vendor.vendorKind,
    },
    fulfillmentOptions: [
      input.product.supportsPickup && {
        type: "pickup",
        title: "Pickup by Self",
        subtitle: "No delivery charges",
      },
      input.product.supportsDelivery && {
        type: "delivery",
        title: "Delivery to Address",
        subtitle: deliveryFulfillmentSubtitle(
          parseNumeric(input.vendor.deliveryFee),
        ),
      },
    ].filter(Boolean),
  };
}

export function serializeOrderSummary(
  order: OrderRow,
  vendorName?: string,
  extras?: { needsPreparation?: boolean; itemCount?: number },
) {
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
    riderName: order.riderName,
    riderPhone: order.riderPhone,
    needsPreparation: extras?.needsPreparation ?? true,
    itemCount: extras?.itemCount,
  };
}

type OrderCustomer = Pick<UserRow, "name" | "phone" | "profileImageUrl">;

function serializeOrderCustomer(customer?: OrderCustomer | null) {
  const imageUrl = toPublicMediaUrl(customer?.profileImageUrl);
  return {
    customer: customer
      ? {
          name: customer.name,
          phone: customer.phone,
          imageUrl,
        }
      : null,
    customerName: customer?.name ?? null,
    customerPhone: customer?.phone ?? null,
    customerPhotoUrl: imageUrl,
  };
}

export function serializeVendorOrderListItem(
  order: OrderRow,
  customer?: OrderCustomer | null,
  items?: OrderItemRow[],
  extras?: {
    distance?: string | null;
    distanceMeters?: number | null;
    needsPreparation?: boolean;
  },
) {
  const itemSummaries =
    items?.map((item) => `${item.quantity}x ${item.productNameSnapshot}`) ?? [];

  return {
    ...serializeOrderSummary(order, undefined, {
      needsPreparation: extras?.needsPreparation,
    }),
    ...serializeOrderCustomer(customer),
    itemCount: items?.length ?? 0,
    itemSummaries,
    distance: extras?.distance ?? null,
    distanceMeters: extras?.distanceMeters ?? null,
  };
}

export function serializeOrderDetail(
  order: OrderRow,
  items: OrderItemRow[],
  vendor: VendorRow,
  extras?: {
    timeline?: Array<{
      fromStatus: string | null;
      toStatus: string;
      reason: string | null;
      createdAt: Date;
    }>;
    actions?: string[];
    paymentConfirmation?: {
      status: string;
      screenshotAssetId: string | null;
      screenshot: {
        assetId: string;
        url: string | null;
        mimeType: string;
        status: string;
      } | null;
      claimedAt: string;
      capturedAt: string | null;
    } | null;
    viewerUserId?: string;
    customer?: OrderCustomer | null;
    delivery?: {
      id: string;
      status: string;
      deliveryPartnerId: string | null;
      partnerName: string | null;
      partnerPhone: string | null;
      assignedAt: string | null;
      pickedUpAt: string | null;
      deliveredAt: string | null;
    } | null;
    refunds?: Array<{
      id: string;
      amount: string;
      status: string;
      provider: string;
      reason: string | null;
      createdAt: string;
    }>;
    disputes?: Array<{
      id: string;
      status: string;
      reason: string;
      createdAt: string;
    }>;
    distance?: string | null;
    distanceMeters?: number | null;
    needsPreparation?: boolean;
    rating?: number | null;
  },
) {
  const itemSummaries = items.map(
    (item) => `${item.quantity}x ${item.productNameSnapshot}`,
  );
  const itemCount = items.reduce((sum, item) => sum + item.quantity, 0);

  return {
    ...serializeOrderSummary(order, vendor.name, {
      needsPreparation: extras?.needsPreparation,
    }),
    distance: extras?.distance ?? null,
    distanceMeters: extras?.distanceMeters ?? null,
    ...serializeOrderCustomer(extras?.customer),
    itemCount,
    itemSummaries,
    shopId: vendor.id,
    shopName: vendor.name,
    nazdikwalaId: vendor.uniqueNazdikwalaId,
    shopPhone: vendor.phone,
    locality: vendor.locality,
    imageUrl: toPublicMediaUrl(vendor.imageUrl),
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
      imageUrl: toPublicMediaUrl(
        (item as { productImageUrl?: string | null }).productImageUrl,
      ),
    })),
    deliveryAddress: order.deliveryAddressSnapshot,
    customerNotes: order.customerNotes,
    couponLabel: order.couponLabel,
    placedAt: order.createdAt.toISOString(),
    fastDelivery: order.fastDelivery === 1,
    acceptedAt: order.acceptedAt?.toISOString() ?? null,
    rejectedAt: order.rejectedAt?.toISOString() ?? null,
    cancelledAt: order.cancelledAt?.toISOString() ?? null,
    deliveredAt: order.deliveredAt?.toISOString() ?? null,
    completedAt: order.completedAt?.toISOString() ?? null,
    customerMarkedPaidAt: order.customerMarkedPaidAt?.toISOString() ?? null,
    disputeDeadlineAt: order.disputeDeadlineAt?.toISOString() ?? null,
    riderName: order.riderName,
    riderPhone: order.riderPhone,
    delivery: extras?.delivery ?? null,
    refunds: extras?.refunds ?? [],
    disputes: extras?.disputes ?? [],
    paymentConfirmation: extras?.paymentConfirmation ?? null,
    timeline:
      extras?.timeline?.map((entry) => ({
        fromStatus: entry.fromStatus,
        toStatus: entry.toStatus,
        reason: entry.reason,
        createdAt: entry.createdAt.toISOString(),
      })) ?? [],
    actions: extras?.actions ?? [],
    rating: extras?.rating ?? null,
  };
}

export function serializeCoupon(coupon: CouponRow) {
  return {
    id: coupon.id,
    vendorId: coupon.vendorId,
    code: coupon.code,
    fundingSource: coupon.fundingSource,
    discountType: coupon.discountType,
    discountValue: Number(coupon.discountValue),
    maximumDiscount: coupon.maximumDiscount
      ? Number(coupon.maximumDiscount)
      : null,
    minimumOrderValue: coupon.minimumOrderValue
      ? Number(coupon.minimumOrderValue)
      : null,
    usageLimit: coupon.usageLimit,
    perUserLimit: coupon.perUserLimit,
    startsAt: coupon.startsAt?.toISOString() ?? null,
    expiresAt: coupon.expiresAt?.toISOString() ?? null,
    isActive: coupon.isActive,
    label: coupon.label,
    createdAt: coupon.createdAt.toISOString(),
  };
}

type CartLineInput = {
  product: ProductRow;
  quantity: number;
  unitPrice: string;
};

function serializeCartLines(vendor: VendorRow, items: CartLineInput[]) {
  return items.map((item) => {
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
      imageUrl: toPublicMediaUrl(item.product.imageUrl),
    };
  });
}

function cartPayload(
  lines: ReturnType<typeof serializeCartLines>,
  vendor?: VendorRow,
) {
  const subtotalMinor = lines.reduce((sum, line) => sum + line.lineTotalMinor, 0);
  return {
    ...(vendor ? { vendorId: vendor.id, vendorName: vendor.name } : {}),
    items: lines,
    subtotalMinor,
    itemCount: lines.reduce((sum, line) => sum + line.quantity, 0),
  };
}

export function serializeCart(vendor: VendorRow, items: CartLineInput[]) {
  return cartPayload(serializeCartLines(vendor, items), vendor);
}

export function serializeMergedCart(
  groups: Array<{ vendor: VendorRow; items: CartLineInput[] }>,
) {
  if (groups.length === 1) {
    const group = groups[0]!;
    return serializeCart(group.vendor, group.items);
  }
  const lines = groups.flatMap((group) =>
    serializeCartLines(group.vendor, group.items),
  );
  return cartPayload(lines);
}
