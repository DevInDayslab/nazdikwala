
import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import {
  badRequest,
  conflict,
  forbidden,
  notFound,
  unauthorized,
} from "../utils/errors.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import { parseNumeric, toMinorUnits } from "../utils/money.js";
import { isVendorOpenForCustomersNow } from "../utils/operating-hours.js";
import {
  serializeCoupon,
  serializeVendorDetail,
} from "../utils/serializers.js";
import { serializeVendorOrdersForList } from "./vendor-order-list.js";

export type CreateVendorInput = {
  name: string;
  latitude: number;
  longitude: number;
  locality?: string;
  address?: string;
  categorySlug?: string;
  customCategoryLabel?: string;
  vendorKind?: "SHOP" | "SERVICE_PROVIDER";
  coverImageUrl?: string;
  coverMedia?: Array<{ type: "IMAGE" | "VIDEO"; url: string }>;
  imageUrl?: string;
  supportsDelivery?: boolean;
  deliveryFee?: number;
  supportsBooking?: boolean;
  upiId?: string;
  upiQrUrl?: string;
  fssaiLicense?: string;
  openTime?: string;
  closeTime?: string;
  operatingHours?: Array<{
    dayOfWeek: number;
    opensAt: string;
    closesAt: string;
    isClosed: boolean;
  }>;
};

export type UpdateVendorInput = {
  name?: string;
  description?: string;
  locality?: string;
  address?: string;
  city?: string;
  latitude?: number;
  longitude?: number;
  coverImageUrl?: string;
  coverMedia?: Array<{ type: "IMAGE" | "VIDEO"; url: string }>;
  imageUrl?: string;
  about?: string;
  categorySlug?: string;
  customCategoryLabel?: string;
  fssaiLicense?: string;
  supportsDelivery?: boolean;
  deliveryFee?: number;
  supportsBooking?: boolean;
  isLateNight?: boolean;
  orderPopupAlertsEnabled?: boolean;
  orderInboxNotificationsEnabled?: boolean;
  openTime?: string;
  closeTime?: string;
  whatsappNumber?: string;
};

// Crockford Base32: no I, L, O or U.
const CROCKFORD = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
const SHOP_NAME_PREFIXES = /^((SHRI|SRI|SHREE|NEW|THE|MS)\s+)+/;
/** 0 is the plain ID, 1..22 are the A..Z tie-breakers. */
const MAX_SHOP_ID_ATTEMPTS = 23;

function shopNameBlock(shopName: string): string {
  const words = shopName
    .toUpperCase()
    .replace(/^\s*M\/S\.?/, "")
    .replace(/[^A-Z0-9\s]/g, "")
    .trim()
    .replace(SHOP_NAME_PREFIXES, "")
    .split(/\s+/)
    .filter(Boolean);

  // Nothing Latin to use, e.g. a name written only in Devanagari.
  if (words.length === 0) return "SHOPXX";
  return words.join("").slice(0, 6).padEnd(6, "X");
}

/** `GX-SHARMA-543210`: shop name plus the last 6 digits of its phone. */
export function generateGloxalShopId(
  shopName: string,
  phone: string,
  collisionAttempt = 0,
): string {
  let last6 = phone.replace(/\D/g, "").slice(-6).padStart(6, "0");
  if (collisionAttempt > 0) {
    last6 = last6.slice(0, 5) + CROCKFORD[collisionAttempt + 9];
  }
  return `GX-${shopNameBlock(shopName)}-${last6}`;
}

export class VendorService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Pick<Env, "apiEnv">,
  ) {}

  private async requireOwnedVendor(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    return vendor;
  }

  async getMyVendor(userId: string) {
    let vendor = await this.requireOwnedVendor(userId);

    const rewrittenImage = toPublicMediaUrl(vendor.imageUrl);
    const rewrittenCover = toPublicMediaUrl(vendor.coverImageUrl);
    const patch: { imageUrl?: string; coverImageUrl?: string } = {};
    if (rewrittenImage && rewrittenImage !== vendor.imageUrl) {
      patch.imageUrl = rewrittenImage;
    }
    if (rewrittenCover && rewrittenCover !== vendor.coverImageUrl) {
      patch.coverImageUrl = rewrittenCover;
    }
    if (!vendor.imageUrl || !vendor.coverImageUrl) {
      const [profileAsset, bannerAsset] = await Promise.all([
        vendor.imageUrl
          ? Promise.resolve(null)
          : this.repos.media.findLatestUploadedByOwner(userId, "profile_image"),
        vendor.coverImageUrl
          ? Promise.resolve(null)
          : this.repos.media.findLatestUploadedByOwner(userId, "vendor_banner"),
      ]);
      if (!vendor.imageUrl && !patch.imageUrl && profileAsset?.url) {
        patch.imageUrl = toPublicMediaUrl(profileAsset.url) ?? profileAsset.url;
      }
      if (!vendor.coverImageUrl && !patch.coverImageUrl && bannerAsset?.url) {
        patch.coverImageUrl =
          toPublicMediaUrl(bannerAsset.url) ?? bannerAsset.url;
      }
    }
    if (Object.keys(patch).length > 0) {
      vendor =
        (await this.repos.vendor.updateVendor(vendor.id, patch)) ?? vendor;
    }

    if (
      this.config.apiEnv !== "production" &&
      vendor.verificationStatus === "PENDING"
    ) {
      vendor =
        (await this.repos.vendor.updateVendor(vendor.id, {
          verificationStatus: "VERIFIED",
        })) ?? vendor;
    }

    const [hours, category, paymentProfile] = await Promise.all([
      this.repos.vendor.getOperatingHours(vendor.id),
      vendor.categoryId
        ? this.repos.vendor.findCategoryById(vendor.categoryId)
        : Promise.resolve(null),
      this.repos.vendor.getPaymentProfile(vendor.id),
    ]);

    const operatingHours = hours.map((row) => ({
      dayOfWeek: row.dayOfWeek,
      opensAt: row.opensAt,
      closesAt: row.closesAt,
      isClosed: row.isClosed,
    }));

    return {
      ...serializeVendorDetail(vendor, {
        categoryName: category?.name,
        isOpenNow: isVendorOpenForCustomersNow(
          vendor.operationalStatus,
          operatingHours,
          { openTime: vendor.openTime, closeTime: vendor.closeTime },
        ),
        operatingHours,
      }),
      verificationStatus: vendor.verificationStatus,
      fssaiLicenseNumber: vendor.fssaiLicenseNumber,
      customCategoryLabel: vendor.customCategoryLabel,
      paymentProfile: paymentProfile
        ? {
            paymentFlow: paymentProfile.paymentFlow,
            upiId: paymentProfile.upiId,
            upiQrUrl: toPublicMediaUrl(paymentProfile.upiQrUrl),
            isVerified: paymentProfile.isVerified,
          }
        : null,
      orderPopupAlertsEnabled: vendor.orderPopupAlertsEnabled,
      orderInboxNotificationsEnabled: vendor.orderInboxNotificationsEnabled,
      categorySlug: category?.slug ?? null,
    };
  }

  async createVendor(userId: string, input: CreateVendorInput) {
    const user = await this.repos.auth.findUserById(userId);
    if (!user) {
      throw unauthorized();
    }
    if (user.role !== "VENDOR") {
      throw unauthorized("Only vendor accounts can create a shop profile");
    }

    const existing = await this.repos.vendor.findByOwnerUserId(userId);
    if (existing) {
      throw conflict("Vendor profile already exists for this account");
    }
    if (!user.phone) {
      throw badRequest("A phone number is required to create a vendor profile");
    }

    let categoryId: string | null = null;
    if (input.categorySlug) {
      const category = await this.repos.vendor.findCategoryBySlug(
        input.categorySlug,
      );
      categoryId = category?.id ?? null;
    }

    const firstOpenDay = input.operatingHours?.find((day) => !day.isClosed);
    const openTime = input.openTime ?? firstOpenDay?.opensAt ?? "09:00";
    const closeTime = input.closeTime ?? firstOpenDay?.closesAt ?? "22:30";

    // Set once here; renaming the shop or changing its phone keeps the ID.
    let shopId: string | null = null;
    for (let attempt = 0; attempt < MAX_SHOP_ID_ATTEMPTS; attempt++) {
      const candidate = generateGloxalShopId(input.name, user.phone, attempt);
      if (!(await this.repos.vendor.findByNazdikwalaId(candidate))) {
        shopId = candidate;
        break;
      }
    }
    if (!shopId) {
      throw conflict("Could not assign a Shop ID. Please contact support.");
    }

    const vendor = await this.repos.vendor.createVendor({
      ownerUserId: userId,
      name: input.name.trim(),
      phone: user.phone,
      whatsappNumber: user.phone,
      uniqueNazdikwalaId: shopId,
      categoryId,
      vendorKind: input.vendorKind ?? "SHOP",
      latitude: String(input.latitude),
      longitude: String(input.longitude),
      locality: input.locality ?? null,
      address: input.address ?? input.locality ?? null,
      coverImageUrl: input.coverImageUrl ?? null,
      imageUrl: input.imageUrl ?? null,
      supportsDelivery: input.supportsDelivery ?? true,
      supportsBooking: input.supportsBooking ?? false,
      deliveryFee: String(input.deliveryFee ?? 0),
      openTime,
      closeTime,
      description: null,
      fssaiLicenseNumber: input.fssaiLicense?.trim() || null,
      customCategoryLabel: input.customCategoryLabel?.trim() || null,
      verificationStatus:
        this.config.apiEnv === "production" ? "PENDING" : "VERIFIED",
    });

    if (input.operatingHours?.length) {
      await this.repos.vendor.insertOperatingHours(
        vendor.id,
        input.operatingHours,
      );
    }

    if (input.upiId?.trim()) {
      await this.repos.vendor.createPaymentProfile({
        vendorId: vendor.id,
        paymentFlow: "DIRECT_UPI",
        upiId: input.upiId.trim(),
        upiQrUrl: input.upiQrUrl ?? null,
      });
    }

    return this.getMyVendor(userId);
  }

  async updateMyVendor(userId: string, input: UpdateVendorInput) {
    const vendor = await this.requireOwnedVendor(userId);

    let categoryId: string | null | undefined;
    if (input.categorySlug !== undefined) {
      if (input.categorySlug) {
        const category = await this.repos.vendor.findCategoryBySlug(
          input.categorySlug,
        );
        categoryId = category?.id ?? null;
      } else {
        categoryId = null;
      }
    }

    const updated = await this.repos.vendor.updateVendor(vendor.id, {
      ...(input.name !== undefined ? { name: input.name.trim() } : {}),
      ...(input.description !== undefined
        ? { description: input.description }
        : {}),
      ...(input.locality !== undefined ? { locality: input.locality } : {}),
      ...(input.address !== undefined ? { address: input.address } : {}),
      ...(input.city !== undefined ? { city: input.city } : {}),
      ...(input.latitude !== undefined
        ? { latitude: String(input.latitude) }
        : {}),
      ...(input.longitude !== undefined
        ? { longitude: String(input.longitude) }
        : {}),
      ...(input.coverImageUrl !== undefined
        ? { coverImageUrl: input.coverImageUrl }
        : {}),
      // The gallery is the source of truth; the first photo stays the
      // single cover that older screens and ads still read.
      ...(input.coverMedia !== undefined
        ? {
            coverMedia: input.coverMedia,
            ...(input.coverMedia.find((m) => m.type === "IMAGE")
              ? {
                  coverImageUrl: input.coverMedia.find(
                    (m) => m.type === "IMAGE",
                  )!.url,
                }
              : {}),
          }
        : {}),
      ...(input.imageUrl !== undefined ? { imageUrl: input.imageUrl } : {}),
      ...(input.about !== undefined ? { about: input.about } : {}),
      ...(categoryId !== undefined ? { categoryId } : {}),
      ...(input.customCategoryLabel !== undefined
        ? { customCategoryLabel: input.customCategoryLabel }
        : {}),
      ...(input.fssaiLicense !== undefined
        ? { fssaiLicenseNumber: input.fssaiLicense }
        : {}),
      ...(input.supportsDelivery !== undefined
        ? { supportsDelivery: input.supportsDelivery }
        : {}),
      ...(input.deliveryFee !== undefined
        ? { deliveryFee: String(input.deliveryFee) }
        : {}),
      ...(input.supportsBooking !== undefined
        ? { supportsBooking: input.supportsBooking }
        : {}),
      ...(input.isLateNight !== undefined
        ? { isLateNight: input.isLateNight }
        : {}),
      ...(input.orderPopupAlertsEnabled !== undefined
        ? { orderPopupAlertsEnabled: input.orderPopupAlertsEnabled }
        : {}),
      ...(input.orderInboxNotificationsEnabled !== undefined
        ? { orderInboxNotificationsEnabled: input.orderInboxNotificationsEnabled }
        : {}),
      ...(input.openTime !== undefined ? { openTime: input.openTime } : {}),
      ...(input.closeTime !== undefined ? { closeTime: input.closeTime } : {}),
      ...(input.whatsappNumber !== undefined
        ? { whatsappNumber: input.whatsappNumber }
        : {}),
    });

    if (!updated) {
      throw notFound("Vendor profile not found");
    }

    return this.getMyVendor(userId);
  }

  async updateMyStatus(
    userId: string,
    operationalStatus: "OPEN" | "CLOSED" | "BUSY",
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const updated = await this.repos.vendor.updateVendor(vendor.id, {
      operationalStatus,
    });
    if (!updated) {
      throw notFound("Vendor profile not found");
    }
    return this.getMyVendor(userId);
  }

  async replaceMyOperatingHours(
    userId: string,
    hours: Array<{
      dayOfWeek: number;
      opensAt: string;
      closesAt: string;
      isClosed: boolean;
    }>,
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    await this.repos.vendor.replaceOperatingHours(vendor.id, hours);

    const firstOpenDay = hours.find((day) => !day.isClosed);
    if (firstOpenDay) {
      await this.repos.vendor.updateVendor(vendor.id, {
        openTime: firstOpenDay.opensAt,
        closeTime: firstOpenDay.closesAt,
      });
    }

    return this.getMyVendor(userId);
  }

  async updateMyPaymentProfile(
    userId: string,
    input: {
      paymentFlow: "RAZORPAY" | "DIRECT_UPI" | "COD";
      upiId?: string;
      upiQrUrl?: string | null;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);

    if (input.paymentFlow === "DIRECT_UPI" && !input.upiId?.trim()) {
      throw badRequest("upiId is required for DIRECT_UPI payment flow");
    }

    await this.repos.vendor.upsertPaymentProfile({
      vendorId: vendor.id,
      paymentFlow: input.paymentFlow,
      upiId: input.upiId?.trim() ?? null,
      ...(input.upiQrUrl !== undefined
        ? { upiQrUrl: input.upiQrUrl?.trim() || null }
        : {}),
    });

    return this.getMyVendor(userId);
  }

  async getDashboard(userId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const [stats, recentOrderRows, nextExpiryAt, catalogProductCount, category] =
      await Promise.all([
        this.repos.vendor.getDashboardStats(vendor.id),
        this.repos.order.listForVendor(vendor.id, "all", 5),
        this.repos.order.findEarliestPendingExpiry(vendor.id),
        this.repos.catalog.countActiveProductsByVendor(vendor.id),
        vendor.categoryId
          ? this.repos.vendor.findCategoryById(vendor.categoryId)
          : Promise.resolve(null),
      ]);
    const recentOrders = await serializeVendorOrdersForList(
      this.repos,
      vendor,
      recentOrderRows,
    );
    const todaySalesMinor = toMinorUnits(parseNumeric(stats.todaySales));

    return {
      todaySalesMinor,
      todaysSalesMinor: todaySalesMinor,
      ordersCount: stats.ordersCount,
      ordersToday: stats.ordersCount,
      pendingCount: stats.pendingCount,
      pendingRequestCount: stats.pendingCount,
      catalogProductCount,
      catalogViews: catalogProductCount,
      adSpendMinor: 0,
      adSpend: "₹0",
      isOnline: vendor.operationalStatus === "OPEN",
      nextExpiryAt: nextExpiryAt?.toISOString() ?? null,
      recentOrders,
    };
  }

  async listDeliveryContacts(userId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const contacts = await this.repos.vendor.listDeliveryContacts(vendor.id);
    return contacts.map((contact) => ({
      id: contact.id,
      name: contact.name,
      phone: contact.phone,
    }));
  }

  async createDeliveryContact(
    userId: string,
    input: { name: string; phone: string },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const saved = await this.repos.vendor.upsertDeliveryContact(
      vendor.id,
      input.name,
      input.phone,
    );
    return { id: saved.id, name: saved.name, phone: saved.phone };
  }

  async deleteDeliveryContact(userId: string, contactId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const deleted = await this.repos.vendor.deleteDeliveryContact(
      vendor.id,
      contactId,
    );
    if (!deleted) throw notFound("Delivery contact not found");
    return { success: true };
  }

  async updateDeliveryContact(
    userId: string,
    contactId: string,
    input: { name: string; phone: string },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const updated = await this.repos.vendor.updateDeliveryContact(
      vendor.id,
      contactId,
      input.name,
      input.phone,
    );
    if (!updated) throw notFound("Delivery contact not found");
    return { id: updated.id, name: updated.name, phone: updated.phone };
  }

  async listMyCoupons(userId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const coupons = await this.repos.coupon.listByVendor(vendor.id);
    return { data: coupons.map(serializeCoupon) };
  }

  async createMyCoupon(
    userId: string,
    input: {
      code: string;
      discountType: "PERCENTAGE" | "FIXED_AMOUNT" | "FREE_DELIVERY";
      discountValue: number;
      maximumDiscount?: number;
      minimumOrderValue?: number;
      usageLimit?: number;
      perUserLimit?: number;
      startsAt?: Date;
      expiresAt?: Date;
      label?: string;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);

    const existing = await this.repos.coupon.findByCode(input.code);
    if (existing) {
      throw conflict("Coupon code already exists");
    }

    const coupon = await this.repos.coupon.createVendorCoupon({
      vendorId: vendor.id,
      code: input.code,
      discountType: input.discountType,
      discountValue: String(input.discountValue),
      maximumDiscount:
        input.maximumDiscount != null
          ? String(input.maximumDiscount)
          : null,
      minimumOrderValue:
        input.minimumOrderValue != null
          ? String(input.minimumOrderValue)
          : null,
      usageLimit: input.usageLimit ?? null,
      perUserLimit: input.perUserLimit ?? null,
      startsAt: input.startsAt ?? null,
      expiresAt: input.expiresAt ?? null,
      label: input.label ?? null,
    });

    return serializeCoupon(coupon);
  }

  async updateMyCouponStatus(
    userId: string,
    couponId: string,
    isActive: boolean,
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const updated = await this.repos.coupon.updateActive(
      couponId,
      vendor.id,
      isActive,
    );
    if (!updated) {
      throw notFound("Coupon not found");
    }
    return serializeCoupon(updated);
  }

  async deleteMyCoupon(userId: string, couponId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const coupon = await this.repos.coupon.findById(couponId);
    if (!coupon || coupon.vendorId !== vendor.id) {
      throw notFound("Coupon not found");
    }

    const redemptions = await this.repos.coupon.countTotalRedemptions(couponId);
    if (redemptions > 0) {
      throw conflict(
        "This coupon has been used. Make it inactive instead of deleting.",
      );
    }

    const deleted = await this.repos.coupon.deleteByVendor(couponId, vendor.id);
    if (!deleted) {
      throw notFound("Coupon not found");
    }
    return { success: true };
  }

  async deleteMyAccount(userId: string) {
    const user = await this.repos.user.getById(userId);
    if (!user) {
      return { success: true };
    }
    if (user.role !== "VENDOR") {
      throw forbidden("Only vendor accounts can delete here");
    }

    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      await this.repos.user.finalizeVendorUserDeletion(userId);
      return { success: true };
    }

    const openOrders = await this.repos.order.countOpenOrdersForVendor(vendor.id);
    if (openOrders > 0) {
      throw conflict(
        "Complete or cancel active orders before deleting your account",
      );
    }

    const vendorHasOrders = await this.repos.order.vendorHasAnyOrders(vendor.id);
    await this.repos.user.deleteVendorAccount({
      userId,
      vendorId: vendor.id,
      vendorHasOrders,
    });
    return { success: true };
  }
}
