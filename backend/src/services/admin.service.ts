import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { AuthUser } from "../types/auth.js";
import { notFound, unauthorized, unprocessable, conflict, isPgUniqueViolation } from "../utils/errors.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import { serializeUser } from "../utils/serializers.js";
import { fromMinorUnits, toMinorUnits } from "../utils/money.js";
import { serializeMasterProductRequest } from "./platform.service.js";
import { verifyMsg91AccessToken } from "../utils/msg91.js";
import { signAccessToken } from "../utils/jwt.js";
import { generateRefreshToken, hashValue } from "../utils/crypto.js";
import { verifyPassword } from "../utils/password.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import type { MediaService } from "./media.service.js";

function slugifyName(value: string) {
  const slug = value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 128);
  return slug || `item-${Date.now().toString(36)}`;
}

function serializeAdminCategory(category: {
  id: string;
  parentId: string | null;
  name: string;
  slug: string;
  description: string | null;
  icon: string | null;
  imageUrl: string | null;
  vendorKind: "SHOP" | "SERVICE_PROVIDER";
  isActive: boolean;
}) {
  return {
    id: category.id,
    parentId: category.parentId,
    name: category.name,
    slug: category.slug,
    description: category.description,
    icon: category.icon,
    imageUrl: category.imageUrl,
    vendorKind: category.vendorKind,
    isActive: category.isActive,
  };
}

function serializeAdminMasterProduct(product: {
  id: string;
  sku: string | null;
  name: string;
  brand: string | null;
  categorySlug: string | null;
  section: string | null;
  quantityLabel: string | null;
  kind: "product" | "dish" | "service";
  imageUrl: string | null;
  description: string | null;
  suggestedMrp: string | null;
  isVeg: boolean | null;
  isActive: boolean;
}) {
  return {
    id: product.id,
    sku: product.sku,
    name: product.name,
    brand: product.brand,
    categorySlug: product.categorySlug,
    section: product.section,
    quantityLabel: product.quantityLabel,
    kind: product.kind,
    imageUrl: product.imageUrl,
    description: product.description,
    suggestedMrpMinor:
      product.suggestedMrp == null ? null : toMinorUnits(product.suggestedMrp),
    isVeg: product.isVeg,
    isActive: product.isActive,
  };
}

export class AdminService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly notificationDispatch?: NotificationDispatchService,
    private readonly media?: MediaService,
  ) {}

  async loginWithPassword(identifier: string, password: string) {
    const user = await this.repos.auth.findUserByIdentifier(identifier);
    if (!user || user.role !== "ADMIN") {
      throw unauthorized("Invalid credentials");
    }
    if (!user.isActive) {
      throw unauthorized("Account is inactive");
    }
    if (!user.passwordHash) {
      throw unauthorized("Invalid credentials");
    }

    const passwordMatches = await verifyPassword(password, user.passwordHash);
    if (!passwordMatches) {
      throw unauthorized("Invalid credentials");
    }
    if (!user.phone) {
      throw unauthorized("Invalid credentials");
    }

    return this.buildAuthResponse({
      id: user.id,
      phone: user.phone,
      role: user.role,
    });
  }

  async loginWithMsg91(accessToken: string) {
    if (!this.config.msg91AuthKey) {
      throw unprocessable("MSG91 auth key is not configured");
    }

    const phone = await verifyMsg91AccessToken({
      accessToken,
      authKey: this.config.msg91AuthKey,
    });

    if (!this.config.adminPhones.includes(phone)) {
      throw unprocessable("Phone is not authorized for admin access");
    }

    let user = await this.repos.auth.findUserByPhone(phone);
    if (!user) {
      user = await this.repos.auth.createUser({
        phone,
        role: "ADMIN",
        name: "Admin",
      });
    } else if (user.role !== "ADMIN") {
      throw unprocessable("User is not an admin");
    }

    return this.buildAuthResponse({
      id: user.id,
      phone,
      role: user.role,
    });
  }

  async getDashboard() {
    const metrics = await this.repos.admin.getDashboardMetrics();
    return {
      ...metrics,
      pendingVendorCount: metrics.pendingVendorCount,
      pendingReportCount: metrics.pendingReportCount,
      pendingProductRequestCount: metrics.pendingProductRequestCount,
    };
  }

  async getAnalytics() {
    return this.repos.admin.getAnalyticsOverview();
  }

  async listUsers(input: {
    search?: string;
    role?: "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER";
    isActive?: boolean;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listUsers(input);
    return {
      data: result.rows.map((user) => this.serializeAdminUser(user)),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async getUser(userId: string) {
    const user = await this.repos.admin.getUserById(userId);
    if (!user || user.role === "ADMIN") {
      throw notFound("User not found");
    }

    const orderCount = await this.repos.admin.countOrdersForUser(userId);
    const orders = await this.repos.order.listForUser(userId, "all", 20);
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);

    return {
      user: this.serializeAdminUser({
        ...user,
        shopName: vendor?.name ?? null,
      }),
      orderCount,
      recentOrders: orders.map((order) => this.serializeOrderSummary(order)),
    };
  }

  async updateUserStatus(userId: string, isActive: boolean) {
    const user = await this.repos.admin.getUserById(userId);
    if (!user || user.role === "ADMIN") {
      throw notFound("User not found");
    }

    const updated = await this.repos.admin.updateUserActive(userId, isActive);
    if (!updated) {
      throw notFound("User not found");
    }

    if (!isActive) {
      await this.repos.auth.revokeAllSessionsForUser(userId);
    }

    return { id: updated.id, isActive: updated.isActive };
  }

  async listVendors(input: {
    search?: string;
    verificationStatus?: "PENDING" | "VERIFIED" | "REJECTED" | "SUSPENDED";
    operationalStatus?: "OPEN" | "CLOSED" | "BUSY";
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listVendors(input);
    return {
      data: result.rows.map((vendor) => this.serializeVendorSummary(vendor)),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listPendingVendors() {
    const vendors = await this.repos.vendor.listByVerificationStatus("PENDING");
    return vendors.map((vendor) => this.serializeVendorSummary(vendor));
  }

  async getVendor(vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }

    const paymentProfile = await this.repos.vendor.getPaymentProfile(vendorId);
    const orderCount = await this.repos.admin.countOrdersForVendor(vendorId);
    const productCount = await this.repos.catalog.countActiveProductsByVendor(
      vendorId,
    );
    const campaigns = await this.repos.ad.listCampaignsByVendor(vendorId, 10);

    return {
      vendor: this.serializeVendorDetail(vendor),
      paymentProfile: paymentProfile
        ? {
            paymentFlow: paymentProfile.paymentFlow,
            upiId: paymentProfile.upiId,
            isVerified: paymentProfile.isVerified,
          }
        : null,
      orderCount,
      productCount,
      recentCampaigns: campaigns.map((c) => ({
        id: c.id,
        name: c.name,
        status: c.status,
        budgetMinor: c.budgetMinor,
        spentMinor: c.spentMinor,
        createdAt: c.createdAt.toISOString(),
      })),
    };
  }

  async getVendorProducts(vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }

    const products = await this.repos.admin.listProductsByVendor(vendorId);
    return {
      data: products.map((product) => ({
        id: product.id,
        name: product.name,
        price: product.price,
        mrp: product.mrp,
        isActive: product.isActive,
        isAvailable: product.isAvailable,
        imageUrl: product.imageUrl,
      })),
    };
  }

  async getVendorOrders(vendorId: string, limit = 25) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }

    const orders = await this.repos.order.listForVendor(vendorId, "all", limit);
    return {
      data: orders.map((order) => this.serializeOrderSummary(order)),
    };
  }

  async updateVendorVerification(
    vendorId: string,
    status: "VERIFIED" | "REJECTED" | "SUSPENDED",
    notes?: string,
  ) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }

    const updated = await this.repos.vendor.updateVerificationStatus(
      vendorId,
      status,
      notes,
    );
    return {
      id: updated!.id,
      verificationStatus: updated!.verificationStatus,
    };
  }

  async updateVendorOperationalStatus(
    vendorId: string,
    operationalStatus: "OPEN" | "CLOSED" | "BUSY",
  ) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }

    const updated = await this.repos.vendor.updateVendor(vendorId, {
      operationalStatus,
    });
    return {
      id: updated!.id,
      operationalStatus: updated!.operationalStatus,
    };
  }

  async listOrders(input: {
    orderStatus?: string;
    paymentStatus?: string;
    paymentMode?: string;
    vendorId?: string;
    userId?: string;
    search?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listOrders({
      search: input.search,
      orderStatus: input.orderStatus as
        | "INITIATED"
        | "PENDING_VENDOR_ACCEPTANCE"
        | "CONFIRMED"
        | "PACKING"
        | "OUT_FOR_DELIVERY"
        | "DELIVERED"
        | "CANCELLED"
        | "REJECTED"
        | "EXPIRED"
        | "DISPUTED"
        | "COMPLETED"
        | undefined,
      paymentStatus: input.paymentStatus as
        | "PENDING"
        | "CAPTURED"
        | "FAILED"
        | "CUSTOMER_MARKED_PAID"
        | "VENDOR_CONFIRMED"
        | "VENDOR_PAYMENT_CONFIRMED"
        | "REFUNDED"
        | "DISPUTED"
        | undefined,
      paymentMode: input.paymentMode as
        | "RAZORPAY"
        | "DIRECT_UPI"
        | "COD"
        | undefined,
      vendorId: input.vendorId,
      userId: input.userId,
      limit: input.limit,
      offset: input.offset,
    });

    return {
      data: result.rows.map((order) => this.serializeOrderSummary(order)),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async getOrder(orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) {
      throw notFound("Order not found");
    }

    const items = await this.repos.order.listItems(orderId);
    const history = await this.repos.order.listStatusHistory(orderId);
    const payments = await this.repos.order.listPayments(orderId);
    const vendor = await this.repos.vendor.findById(order.vendorId);
    const customer = await this.repos.admin.getUserById(order.userId);

    return {
      order: this.serializeOrderDetail(order),
      items: items.map((item) => ({
        id: item.id,
        productNameSnapshot: item.productNameSnapshot,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        lineTotal: item.lineTotal,
        note: item.note,
      })),
      timeline: history.map((entry) => ({
        id: entry.id,
        fromStatus: entry.fromStatus,
        toStatus: entry.toStatus,
        reason: entry.reason,
        createdAt: entry.createdAt.toISOString(),
      })),
      payments: payments.map((payment) => ({
        id: payment.id,
        provider: payment.provider,
        paymentMode: payment.paymentMode,
        amount: payment.amount,
        status: payment.status,
        capturedAt: payment.capturedAt?.toISOString() ?? null,
        createdAt: payment.createdAt.toISOString(),
      })),
      vendor: vendor
        ? { id: vendor.id, name: vendor.name, phone: vendor.phone }
        : null,
      customer: customer
        ? {
            id: customer.id,
            name: customer.name,
            phone: customer.phone,
            email: customer.email,
          }
        : null,
    };
  }

  async listReports(
    status?: "PENDING" | "REVIEWING" | "RESOLVED" | "DISMISSED",
  ) {
    const rows = await this.repos.report.listByStatus(status);
    // The customer app reports a story as "Story <id>" in the details.
    const storyIdOf = (details: string | null) =>
      details?.match(/^Story ([0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})$/)?.[1];
    const stories = new Map(
      (
        await this.repos.story.findByIds(
          rows.flatMap((row) => storyIdOf(row.details) ?? []),
        )
      ).map((story) => [story.id, story]),
    );
    const reportedStory = (row: (typeof rows)[number]) => {
      const id = storyIdOf(row.details);
      if (!id) return null;
      const story = stories.get(id);
      // Details are typed by the reporter, so the shop has to match too.
      if (!story || story.vendorId !== row.vendorId) {
        return { id, removed: true as const };
      }
      return {
        id,
        removed: false as const,
        text: story.text,
        imageUrl: toPublicMediaUrl(story.imageUrl),
      };
    };
    return rows.map((row) => ({
      story: reportedStory(row),
      id: row.id,
      reporterUserId: row.reporterUserId,
      vendorId: row.vendorId,
      productId: row.productId,
      orderId: row.orderId,
      reportedUserId: row.reportedUserId,
      reason: row.reason,
      details: row.details,
      status: row.status,
      adminNotes: row.adminNotes,
      createdAt: row.createdAt.toISOString(),
    }));
  }

  async resolveReport(
    reportId: string,
    status: "REVIEWING" | "RESOLVED" | "DISMISSED",
    adminNotes?: string,
  ) {
    const updated = await this.repos.report.updateStatus(
      reportId,
      status,
      adminNotes,
    );
    if (!updated) {
      throw notFound("Report not found");
    }
    return {
      id: updated.id,
      status: updated.status,
      adminNotes: updated.adminNotes,
    };
  }

  async removeStory(storyId: string) {
    if (!(await this.repos.story.remove(storyId))) {
      throw notFound("Story not found");
    }
    return { deleted: true };
  }

  async listDisputedOrders() {
    const orders = await this.repos.admin.listDisputedOrders();
    return orders.map((order) => this.serializeOrderSummary(order));
  }

  async resolveDisputedOrder(
    orderId: string,
    resolution: "confirm_payment" | "cancel_order",
    notes?: string,
  ) {
    const order = await this.repos.order.findById(orderId);
    if (!order) {
      throw notFound("Order not found");
    }
    const paymentDisputed =
      order.paymentStatus === "DISPUTED" || order.orderStatus === "DISPUTED";
    if (!paymentDisputed && !(await this.repos.payment.findOpenDispute(orderId))) {
      throw unprocessable("Order is not in disputed state");
    }
    await this.repos.payment.resolveOpenDisputes(orderId, notes);

    // Nothing to change on an order that was never put into the disputed state.
    if (!paymentDisputed && resolution === "confirm_payment") {
      return { id: order.id, paymentStatus: order.paymentStatus, resolution };
    }

    if (resolution === "confirm_payment") {
      const updated = await this.repos.order.updateOrderStatus({
        orderId,
        fromStatus: order.orderStatus,
        toStatus: order.orderStatus,
        paymentStatus: "VENDOR_PAYMENT_CONFIRMED",
        reason: notes,
        timestamps: { disputeDeadlineAt: null },
      });
      return {
        id: updated!.id,
        paymentStatus: updated!.paymentStatus,
        resolution,
      };
    }

    const updated = await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: "CANCELLED",
      paymentStatus: "DISPUTED",
      reason: notes ?? "Cancelled by admin after payment dispute",
      timestamps: {
        cancelledAt: new Date(),
        disputeDeadlineAt: null,
      },
    });

    return {
      id: updated!.id,
      orderStatus: updated!.orderStatus,
      paymentStatus: updated!.paymentStatus,
      resolution,
    };
  }

  async listPayments(input: {
    status?: string;
    paymentMode?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listPayments({
      status: input.status,
      paymentMode: input.paymentMode as
        | "RAZORPAY"
        | "DIRECT_UPI"
        | "COD"
        | undefined,
      limit: input.limit,
      offset: input.offset,
    });

    return {
      data: result.rows.map((payment) => ({
        id: payment.id,
        orderId: payment.orderId,
        provider: payment.provider,
        paymentMode: payment.paymentMode,
        amount: payment.amount,
        status: payment.status,
        capturedAt: payment.capturedAt?.toISOString() ?? null,
        createdAt: payment.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listRefunds(input: { limit?: number; offset?: number }) {
    const result = await this.repos.admin.listRefunds(input);
    return {
      data: result.rows.map((refund) => ({
        id: refund.id,
        orderId: refund.orderId,
        paymentId: refund.paymentId,
        provider: refund.provider,
        amount: refund.amount,
        status: refund.status,
        reason: refund.reason,
        createdAt: refund.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listDeliveryPartners(input: {
    verificationStatus?: string;
    availabilityStatus?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listDeliveryPartners({
      verificationStatus: input.verificationStatus as
        | "PENDING"
        | "VERIFIED"
        | "REJECTED"
        | "SUSPENDED"
        | undefined,
      availabilityStatus: input.availabilityStatus as
        | "ONLINE"
        | "OFFLINE"
        | "SUSPENDED"
        | undefined,
      limit: input.limit,
      offset: input.offset,
    });

    return {
      data: result.rows.map((partner) => ({
        id: partner.id,
        userId: partner.userId,
        name: partner.name,
        phone: partner.phone,
        vehicleType: partner.vehicleType,
        verificationStatus: partner.verificationStatus,
        availabilityStatus: partner.availabilityStatus,
        cashInHand: partner.cashInHand,
        cashLimit: partner.cashLimit,
        createdAt: partner.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async getDeliveryPartner(partnerId: string) {
    const partner = await this.repos.delivery.findPartnerById(partnerId);
    if (!partner) {
      throw notFound("Delivery partner not found");
    }

    const assignments = await this.repos.admin.listDeliveriesForPartner(
      partnerId,
    );

    return {
      partner: {
        id: partner.id,
        userId: partner.userId,
        name: partner.name,
        phone: partner.phone,
        vehicleType: partner.vehicleType,
        verificationStatus: partner.verificationStatus,
        availabilityStatus: partner.availabilityStatus,
        cashInHand: partner.cashInHand,
        cashLimit: partner.cashLimit,
        createdAt: partner.createdAt.toISOString(),
      },
      assignments: assignments.map((delivery) => ({
        id: delivery.id,
        orderId: delivery.orderId,
        status: delivery.status,
        deliveryType: delivery.deliveryType,
        assignedAt: delivery.assignedAt?.toISOString() ?? null,
        deliveredAt: delivery.deliveredAt?.toISOString() ?? null,
        createdAt: delivery.createdAt.toISOString(),
      })),
    };
  }

  async updateDeliveryPartnerVerification(
    partnerId: string,
    verificationStatus: "VERIFIED" | "REJECTED" | "SUSPENDED",
  ) {
    const partner = await this.repos.delivery.findPartnerById(partnerId);
    if (!partner) {
      throw notFound("Delivery partner not found");
    }

    const updated = await this.repos.delivery.updatePartner(partnerId, {
      verificationStatus,
    });

    return {
      id: updated!.id,
      verificationStatus: updated!.verificationStatus,
    };
  }

  async listAdCampaigns(input: {
    status?: string;
    vendorId?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listAdCampaigns({
      status: input.status as
        | "DRAFT"
        | "PENDING"
        | "ACTIVE"
        | "PAUSED"
        | "COMPLETED"
        | "REJECTED"
        | undefined,
      vendorId: input.vendorId,
      limit: input.limit,
      offset: input.offset,
    });

    const creatives = await Promise.all(
      result.rows.map(async (campaign) => {
        const [ad] = await this.repos.ad.listAdsByCampaign(campaign.id);
        return ad
          ? {
              adType: ad.adType,
              title: ad.title,
              imageUrl: toPublicMediaUrl(ad.imageUrl),
              design: ad.design,
            }
          : null;
      }),
    );

    return {
      data: result.rows.map((campaign, index) => ({
        id: campaign.id,
        ad: creatives[index],
        vendorId: campaign.vendorId,
        name: campaign.name,
        status: campaign.status,
        budgetMinor: campaign.budgetMinor,
        spentMinor: campaign.spentMinor,
        bidAmountMinor: campaign.bidAmountMinor,
        startsAt: campaign.startsAt.toISOString(),
        endsAt: campaign.endsAt?.toISOString() ?? null,
        createdAt: campaign.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async getAdCampaign(campaignId: string) {
    const campaign = await this.repos.ad.findCampaignById(campaignId);
    if (!campaign) {
      throw notFound("Ad campaign not found");
    }

    const ads = await this.repos.ad.listAdsByCampaign(campaignId);
    let totalImpressions = 0;
    let totalClicks = 0;
    for (const ad of ads) {
      totalImpressions += await this.repos.ad.countEventsByAd(
        ad.id,
        "IMPRESSION",
      );
      totalClicks += await this.repos.ad.countEventsByAd(ad.id, "CLICK");
    }

    return {
      campaign: {
        id: campaign.id,
        vendorId: campaign.vendorId,
        name: campaign.name,
        status: campaign.status,
        budgetMinor: campaign.budgetMinor,
        spentMinor: campaign.spentMinor,
        dailyBudgetMinor: campaign.dailyBudgetMinor,
        bidAmountMinor: campaign.bidAmountMinor,
        startsAt: campaign.startsAt.toISOString(),
        endsAt: campaign.endsAt?.toISOString() ?? null,
        createdAt: campaign.createdAt.toISOString(),
      },
      ads: ads.map((ad) => ({
        id: ad.id,
        adType: ad.adType,
        status: ad.status,
        title: ad.title,
        productId: ad.productId,
        categoryId: ad.categoryId,
        jobId: ad.jobId,
      })),
      analytics: {
        impressions: totalImpressions,
        clicks: totalClicks,
      },
    };
  }

  async reviewAdCampaign(
    campaignId: string,
    action: "APPROVE" | "REJECT",
    reason?: string,
  ) {
    const campaign = await this.repos.ad.findCampaignById(campaignId);
    if (!campaign) {
      throw notFound("Ad campaign not found");
    }
    if (campaign.status !== "PENDING") {
      throw unprocessable("Only pending campaigns can be reviewed");
    }

    if (action === "REJECT") {
      const updated = await this.repos.ad.updateCampaign(campaignId, {
        status: "REJECTED",
      });
      const adsList = await this.repos.ad.listAdsByCampaign(campaignId);
      for (const ad of adsList) {
        await this.repos.ad.updateAd(ad.id, { status: "INACTIVE" });
      }
      return this.getAdCampaign(updated!.id);
    }

    void reason;
    const updated = await this.repos.ad.updateCampaign(campaignId, {
      status: "ACTIVE",
    });
    return this.getAdCampaign(updated!.id);
  }

  async listCoupons(input: {
    fundingSource?: string;
    isActive?: boolean;
    vendorId?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listCoupons({
      fundingSource: input.fundingSource as "PLATFORM" | "VENDOR" | undefined,
      isActive: input.isActive,
      vendorId: input.vendorId,
      limit: input.limit,
      offset: input.offset,
    });

    const data = await Promise.all(
      result.rows.map(async (coupon) => ({
        id: coupon.id,
        code: coupon.code,
        vendorId: coupon.vendorId,
        fundingSource: coupon.fundingSource,
        discountType: coupon.discountType,
        discountValue: coupon.discountValue,
        maximumDiscount: coupon.maximumDiscount,
        minimumOrderValue: coupon.minimumOrderValue,
        usageLimit: coupon.usageLimit,
        perUserLimit: coupon.perUserLimit,
        isActive: coupon.isActive,
        label: coupon.label,
        startsAt: coupon.startsAt?.toISOString() ?? null,
        expiresAt: coupon.expiresAt?.toISOString() ?? null,
        redemptionCount: await this.repos.admin.countCouponRedemptions(
          coupon.id,
        ),
        createdAt: coupon.createdAt.toISOString(),
      })),
    );

    return {
      data,
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async createPlatformCoupon(input: {
    code: string;
    discountType: "PERCENTAGE" | "FIXED_AMOUNT" | "FREE_DELIVERY";
    discountValue: string;
    maximumDiscount?: string;
    minimumOrderValue?: string;
    usageLimit?: number;
    perUserLimit?: number;
    startsAt?: string;
    expiresAt?: string;
    label?: string;
  }) {
    const coupon = await this.repos.admin.createPlatformCoupon({
      code: input.code.toUpperCase(),
      fundingSource: "PLATFORM",
      discountType: input.discountType,
      discountValue: input.discountValue,
      maximumDiscount: input.maximumDiscount ?? null,
      minimumOrderValue: input.minimumOrderValue ?? null,
      usageLimit: input.usageLimit ?? null,
      perUserLimit: input.perUserLimit ?? null,
      startsAt: input.startsAt ? new Date(input.startsAt) : null,
      expiresAt: input.expiresAt ? new Date(input.expiresAt) : null,
      label: input.label ?? null,
      isActive: true,
    });

    return {
      id: coupon!.id,
      code: coupon!.code,
      fundingSource: coupon!.fundingSource,
      isActive: coupon!.isActive,
    };
  }

  async updateCouponStatus(couponId: string, isActive: boolean) {
    const updated = await this.repos.admin.updateCouponActive(
      couponId,
      isActive,
    );
    if (!updated) {
      throw notFound("Coupon not found");
    }
    return { id: updated.id, isActive: updated.isActive };
  }

  async listCategories() {
    const categories = await this.repos.admin.listCategories();
    return {
      data: categories.map(serializeAdminCategory),
    };
  }

  async createCategory(input: {
    name: string;
    vendorKind?: "SHOP" | "SERVICE_PROVIDER";
    slug?: string;
    icon?: string;
    imageUrl?: string;
  }) {
    const slug = input.slug ?? slugifyName(input.name);
    try {
      const category = await this.repos.admin.createCategory({
        name: input.name,
        slug,
        vendorKind: input.vendorKind ?? "SHOP",
        icon: input.icon,
        imageUrl: input.imageUrl,
        isActive: true,
      });
      return serializeAdminCategory(category);
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        throw conflict("A category with this slug already exists");
      }
      throw error;
    }
  }

  async updateCategory(
    categoryId: string,
    input: {
      name?: string;
      vendorKind?: "SHOP" | "SERVICE_PROVIDER";
      icon?: string | null;
      imageUrl?: string | null;
      isActive?: boolean;
    },
  ) {
    const existing = await this.repos.admin.findCategoryById(categoryId);
    if (!existing) {
      throw notFound("Category not found");
    }
    const updated = await this.repos.admin.updateCategory(categoryId, {
      ...(input.name !== undefined ? { name: input.name } : {}),
      ...(input.vendorKind !== undefined ? { vendorKind: input.vendorKind } : {}),
      ...(input.icon !== undefined ? { icon: input.icon } : {}),
      ...(input.imageUrl !== undefined ? { imageUrl: input.imageUrl } : {}),
      ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
    });
    if (!updated) {
      throw notFound("Category not found");
    }
    await this.dropReplacedImage(existing.imageUrl, input.imageUrl);
    return serializeAdminCategory(updated);
  }

  async deleteCategory(categoryId: string) {
    const category = await this.repos.admin.findCategoryById(categoryId);
    if (!category) {
      throw notFound("Category not found");
    }
    if (await this.repos.admin.categoryIsInUse(categoryId)) {
      throw conflict(
        "Category is still used by vendors or listings and cannot be deleted",
      );
    }
    await this.repos.masterCatalog.deleteByCategorySlug(category.slug);
    const deleted = await this.repos.admin.deleteCategory(categoryId);
    if (!deleted) {
      throw notFound("Category not found");
    }
    return { id: deleted.id, deleted: true };
  }

  async listHomeBanners(options: { activeOnly?: boolean } = {}) {
    const rows = await this.repos.admin.listHomeBanners(options);
    return {
      data: rows.map((row) => ({
        id: row.id,
        title: row.title,
        imageUrl: toPublicMediaUrl(row.imageUrl),
        backgroundColor: row.backgroundColor,
        link: row.link,
        sortOrder: row.sortOrder,
        isActive: row.isActive,
      })),
    };
  }

  async createHomeBanner(input: {
    title: string;
    imageUrl: string;
    backgroundColor: string;
    link?: string | null;
    sortOrder?: number;
    isActive?: boolean;
  }) {
    const created = await this.repos.admin.createHomeBanner(input);
    return { id: created.id };
  }

  async updateHomeBanner(
    bannerId: string,
    patch: {
      title?: string;
      imageUrl?: string;
      backgroundColor?: string;
      link?: string | null;
      sortOrder?: number;
      isActive?: boolean;
    },
  ) {
    const existing = await this.repos.admin.findHomeBannerById(bannerId);
    if (!existing) {
      throw notFound("Banner not found");
    }
    await this.repos.admin.updateHomeBanner(bannerId, patch);
    await this.dropReplacedImage(existing.imageUrl, patch.imageUrl);
    return { id: bannerId };
  }

  async deleteHomeBanner(bannerId: string) {
    const existing = await this.repos.admin.findHomeBannerById(bannerId);
    if (!existing) {
      throw notFound("Banner not found");
    }
    await this.repos.admin.deleteHomeBanner(bannerId);
    await this.dropReplacedImage(existing.imageUrl, null);
    return { id: bannerId, deleted: true };
  }

  async listMasterProducts(input: {
    search?: string;
    categorySlug?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listMasterProducts(input);
    return {
      data: result.rows.map(serializeAdminMasterProduct),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async createMasterProduct(input: {
    name: string;
    categorySlug: string;
    brand?: string | null;
    section?: string | null;
    kind?: "product" | "dish" | "service";
    suggestedMrpMinor?: number | null;
    quantityLabel?: string | null;
    isVeg?: boolean | null;
    description?: string | null;
    imageUrl?: string | null;
    isActive?: boolean;
  }) {
    const category = await this.repos.admin.findCategoryBySlug(input.categorySlug);
    if (!category) {
      throw notFound("Category not found");
    }
    const kind =
      input.kind ??
      (category.vendorKind === "SERVICE_PROVIDER" ? "service" : "product");
    const sku = `${slugifyName(input.name).slice(0, 100)}-${Date.now().toString(36)}`;
    const product = await this.repos.masterCatalog.create({
      sku,
      name: input.name,
      brand: input.brand || null,
      categorySlug: category.slug,
      section: input.section || null,
      kind,
      suggestedMrp:
        input.suggestedMrpMinor == null
          ? null
          : fromMinorUnits(input.suggestedMrpMinor),
      quantityLabel: input.quantityLabel || null,
      isVeg: input.isVeg ?? null,
      description: input.description || null,
      imageUrl: input.imageUrl || null,
      isActive: input.isActive ?? true,
    });
    return serializeAdminMasterProduct(product);
  }

  async updateMasterProduct(
    productId: string,
    input: {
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
    },
  ) {
    const existing = await this.repos.masterCatalog.findById(productId);
    if (!existing) {
      throw notFound("Master product not found");
    }
    let categorySlug = existing.categorySlug;
    if (input.categorySlug !== undefined) {
      const category = await this.repos.admin.findCategoryBySlug(
        input.categorySlug,
      );
      if (!category) {
        throw notFound("Category not found");
      }
      categorySlug = category.slug;
    }
    const updated = await this.repos.masterCatalog.updateById(productId, {
      ...(input.name !== undefined ? { name: input.name } : {}),
      ...(input.categorySlug !== undefined ? { categorySlug } : {}),
      ...(input.brand !== undefined ? { brand: input.brand } : {}),
      ...(input.section !== undefined ? { section: input.section } : {}),
      ...(input.kind !== undefined ? { kind: input.kind } : {}),
      ...(input.suggestedMrpMinor !== undefined
        ? {
            suggestedMrp:
              input.suggestedMrpMinor == null
                ? null
                : fromMinorUnits(input.suggestedMrpMinor),
          }
        : {}),
      ...(input.quantityLabel !== undefined
        ? { quantityLabel: input.quantityLabel }
        : {}),
      ...(input.isVeg !== undefined ? { isVeg: input.isVeg } : {}),
      ...(input.description !== undefined
        ? { description: input.description }
        : {}),
      ...(input.imageUrl !== undefined ? { imageUrl: input.imageUrl } : {}),
      ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
    });
    if (!updated) {
      throw notFound("Master product not found");
    }
    await this.dropReplacedImage(existing.imageUrl, input.imageUrl);
    return serializeAdminMasterProduct(updated);
  }

  async deleteMasterProduct(productId: string) {
    const existing = await this.repos.masterCatalog.findById(productId);
    if (!existing) {
      throw notFound("Master product not found");
    }
    const deleted = await this.repos.masterCatalog.deleteById(productId);
    if (!deleted) {
      throw notFound("Master product not found");
    }
    await this.dropReplacedImage(existing.imageUrl, null);
    return { id: deleted.id, deleted: true };
  }

  private async dropReplacedImage(
    previous: string | null | undefined,
    next: string | null | undefined,
  ) {
    if (next === undefined) return;
    if ((previous ?? "") === (next ?? "")) return;
    try {
      await this.media?.deleteUnusedByUrl(previous);
    } catch {
      // ponytail: leftover bytes if storage delete fails; retry is the upgrade.
    }
  }

  async listCustomListings(input: {
    kind: "product" | "service";
    limit?: number;
    offset?: number;
  }) {
    if (input.kind === "service") {
      const result = await this.repos.admin.listCustomServiceListings(input);
      return {
        data: result.rows.map((row) => ({
          id: row.service.id,
          kind: "service" as const,
          name: row.service.name,
          vendorName: row.vendorName,
          imageUrl: row.service.imageUrl,
          priceMinor: toMinorUnits(row.service.price),
          createdAt: row.service.createdAt.toISOString(),
        })),
        total: result.total,
        limit: input.limit ?? 25,
        offset: input.offset ?? 0,
      };
    }

    const result = await this.repos.admin.listCustomProductListings(input);
    return {
      data: result.rows.map((row) => ({
        id: row.product.id,
        kind: "product" as const,
        name: row.product.name,
        vendorName: row.vendorName,
        imageUrl: row.product.imageUrl,
        mrpMinor: toMinorUnits(row.product.mrp),
        priceMinor: toMinorUnits(row.product.price),
        createdAt: row.product.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async reviewCustomListing(
    listingId: string,
    kind: "product" | "service",
    action: "clear" | "add_to_master",
  ) {
    if (kind === "service") {
      const service = await this.repos.admin.findServiceById(listingId);
      if (!service || !service.needsReview) {
        throw notFound("Custom listing not found");
      }
      if (action === "add_to_master") {
        await this.repos.masterCatalog.upsertFromCustom({
          sku: `custom-svc-${service.id.slice(0, 8)}`,
          name: service.name,
          imageUrl: service.imageUrl,
          suggestedMrp: service.price,
          kind: "service",
        });
      }
      const updated = await this.repos.admin.clearServiceReview(listingId);
      return { id: updated?.id, kind, needsReview: false };
    }

    const product = await this.repos.admin.findProductById(listingId);
    if (!product || !product.needsReview) {
      throw notFound("Custom listing not found");
    }
    if (action === "add_to_master") {
      const master = await this.repos.masterCatalog.upsertFromCustom({
        sku: `custom-${product.id.slice(0, 8)}`,
        name: product.name,
        quantityLabel: product.quantityLabel,
        imageUrl: product.imageUrl,
        suggestedMrp: product.mrp,
        isVeg: product.isVeg,
        kind: "product",
      });
      if (master) {
        await this.repos.admin.attachMasterProduct(product.id, master.id);
      }
      return { id: product.id, kind, needsReview: false, masterProductId: master?.id };
    }
    await this.repos.admin.clearProductReview(listingId);
    return { id: product.id, kind, needsReview: false };
  }

  async listMasterProductRequests(input: {
    status?: "PENDING" | "APPROVED" | "REJECTED";
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.masterCatalog.listRequests(input);
    return {
      data: result.rows.map(serializeMasterProductRequest),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async reviewMasterProductRequest(
    requestId: string,
    status: "APPROVED" | "REJECTED",
    adminNotes?: string,
  ) {
    const request = await this.repos.masterCatalog.findRequestById(requestId);
    if (!request) {
      throw notFound("Product request not found");
    }
    if (request.status !== "PENDING") {
      throw unprocessable("Product request has already been reviewed");
    }

    if (status === "REJECTED") {
      const updated = await this.repos.masterCatalog.updateRequest(requestId, {
        status: "REJECTED",
        adminNotes: adminNotes?.trim(),
        reviewedAt: new Date(),
      });
      if (!updated) {
        throw unprocessable("Could not update product request");
      }
      return serializeMasterProductRequest(updated);
    }

    const master = await this.repos.masterCatalog.create({
      name: request.name,
      description: request.description,
      categorySlug: request.categorySlug,
      imageUrl: request.imageUrl,
      suggestedMrp: request.mrp,
      isActive: true,
    });
    if (!master) {
      throw unprocessable("Could not create master product");
    }
    const updated = await this.repos.masterCatalog.updateRequest(requestId, {
      status: "APPROVED",
      adminNotes: adminNotes?.trim(),
      masterProductId: master.id,
      reviewedAt: new Date(),
    });
    if (!updated) {
      throw unprocessable("Could not update product request");
    }
    return {
      ...serializeMasterProductRequest(updated),
      masterProduct: {
        id: master.id,
        name: master.name,
        suggestedMrpMinor: toMinorUnits(master.suggestedMrp ?? request.mrp),
      },
    };
  }

  async listJobs(input: {
    status?: string;
    vendorId?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listJobs({
      status: input.status as "ACTIVE" | "PAUSED" | "FILLED" | "EXPIRED" | undefined,
      vendorId: input.vendorId,
      limit: input.limit,
      offset: input.offset,
    });

    return {
      data: result.rows.map((job) => ({
        id: job.id,
        vendorId: job.vendorId,
        title: job.title,
        status: job.status,
        employmentType: job.employmentType,
        salaryMin: job.salaryMin,
        salaryMax: job.salaryMax,
        location: job.location,
        expiresAt: job.expiresAt?.toISOString() ?? null,
        createdAt: job.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listServices(input: {
    vendorId?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listServices(input);
    return {
      data: result.rows.map((service) => ({
        id: service.id,
        vendorId: service.vendorId,
        name: service.name,
        price: service.price,
        durationMinutes: service.durationMinutes,
        isActive: service.isActive,
        isAvailable: service.isAvailable,
        createdAt: service.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listTableBookings(input: {
    status?: string;
    vendorId?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listTableBookings({
      status: input.status as
        | "REQUESTED"
        | "CONFIRMED"
        | "CANCELLED"
        | "COMPLETED"
        | "NO_SHOW"
        | undefined,
      vendorId: input.vendorId,
      limit: input.limit,
      offset: input.offset,
    });

    return {
      data: result.rows.map((booking) => ({
        id: booking.id,
        vendorId: booking.vendorId,
        userId: booking.userId,
        bookingDate: booking.bookingDate,
        bookingTime: booking.bookingTime,
        partySize: booking.guestCount,
        status: booking.status,
        notes: booking.notes,
        createdAt: booking.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listEvents(input: {
    status?: string;
    limit?: number;
    offset?: number;
  }) {
    const result = await this.repos.admin.listEvents({
      status: input.status as
        | "DRAFT"
        | "PUBLISHED"
        | "CANCELLED"
        | "COMPLETED"
        | undefined,
      limit: input.limit,
      offset: input.offset,
    });

    return {
      data: result.rows.map((event) => ({
        id: event.id,
        title: event.title,
        status: event.status,
        venueName: event.venueName,
        address: event.address,
        startsAt: event.startsAt.toISOString(),
        endsAt: event.endsAt?.toISOString() ?? null,
        createdAt: event.createdAt.toISOString(),
      })),
      total: result.total,
      limit: input.limit ?? 25,
      offset: input.offset ?? 0,
    };
  }

  async listNotifications(limit = 50) {
    const rows = await this.repos.admin.listRecentNotifications(limit);
    return {
      data: rows.map((notification) => ({
        id: notification.id,
        userId: notification.userId,
        type: notification.type,
        title: notification.title,
        body: notification.body,
        readAt: notification.readAt?.toISOString() ?? null,
        createdAt: notification.createdAt.toISOString(),
      })),
    };
  }

  async broadcastNotification(input: {
    type?: "SYSTEM" | "PROMOTION";
    userId?: string;
    role?: "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER";
    title: string;
    body: string;
  }) {
    if (!this.notificationDispatch) {
      throw unprocessable("Notification dispatch is not configured");
    }

    if (input.userId) {
      await this.notificationDispatch.notify({
        userId: input.userId,
        type: input.type ?? "SYSTEM",
        title: input.title,
        body: input.body,
      });
      return { sent: 1 };
    }

    if (!input.role) {
      throw unprocessable("Either userId or role is required");
    }

    const users = await this.repos.admin.listUsers({
      role: input.role,
      isActive: true,
      limit: 500,
    });

    let sent = 0;
    for (const user of users.rows) {
      await this.notificationDispatch.notify({
        userId: user.id,
        type: input.type ?? "SYSTEM",
        title: input.title,
        body: input.body,
      });
      sent += 1;
    }

    return { sent };
  }

  getSettings() {
    return {
      apiEnv: this.config.apiEnv,
      features: {
        razorpayEnabled: Boolean(this.config.razorpay.keyId),
        fcmEnabled: Boolean(this.config.fcm.projectId),
        whatsappEnabled: Boolean(this.config.whatsapp.phoneNumberId),
        msg91Enabled: Boolean(this.config.msg91AuthKey),
      },
      blockedCapabilities: [
        "settlements",
        "wallet_payouts",
        "ledger_entries",
        "ad_wallet_admin",
      ],
      notes: [
        "Settlements and wallet payouts are not yet implemented in the backend.",
        "Platform-funded coupons apply only to Razorpay (platform-controlled) orders.",
      ],
    };
  }

  private serializeAdminUser(user: {
    id: string;
    phone: string | null;
    email: string | null;
    name: string | null;
    shopName?: string | null;
    role: string;
    isActive: boolean;
    isPremium?: boolean;
    isVerified?: boolean;
    createdAt: Date;
  }) {
    return {
      id: user.id,
      phone: user.phone,
      email: user.email,
      name: user.name,
      shopName: user.shopName ?? null,
      role: user.role,
      isActive: user.isActive,
      isPremium: user.isPremium ?? false,
      isVerified: user.isVerified ?? false,
      createdAt: user.createdAt.toISOString(),
    };
  }

  private serializeVendorSummary(vendor: {
    id: string;
    name: string;
    phone: string | null;
    locality: string | null;
    verificationStatus: string;
    operationalStatus?: string;
    uniqueNazdikwalaId?: string;
    ratingAverage?: string | null;
    createdAt: Date;
  }) {
    return {
      id: vendor.id,
      name: vendor.name,
      phone: vendor.phone,
      locality: vendor.locality,
      verificationStatus: vendor.verificationStatus,
      operationalStatus: vendor.operationalStatus,
      uniqueNazdikwalaId: vendor.uniqueNazdikwalaId,
      ratingAverage: vendor.ratingAverage,
      createdAt: vendor.createdAt.toISOString(),
    };
  }

  private serializeVendorDetail(
    vendor: NonNullable<Awaited<ReturnType<Repositories["vendor"]["findById"]>>>,
  ) {
    return {
      id: vendor.id,
      ownerUserId: vendor.ownerUserId,
      name: vendor.name,
      phone: vendor.phone,
      whatsappNumber: vendor.whatsappNumber,
      uniqueNazdikwalaId: vendor.uniqueNazdikwalaId,
      locality: vendor.locality,
      address: vendor.address,
      city: vendor.city,
      categoryId: vendor.categoryId,
      vendorKind: vendor.vendorKind,
      verificationStatus: vendor.verificationStatus,
      operationalStatus: vendor.operationalStatus,
      isLateNight: vendor.isLateNight,
      supportsDelivery: vendor.supportsDelivery,
      supportsBooking: vendor.supportsBooking,
      deliveryFee: vendor.deliveryFee,
      ratingAverage: vendor.ratingAverage,
      completedOrdersCount: vendor.completedOrdersCount,
      description: vendor.description,
      createdAt: vendor.createdAt.toISOString(),
    };
  }

  private serializeOrderSummary(
    order: Awaited<ReturnType<Repositories["order"]["findById"]>>,
  ) {
    return {
      id: order!.id,
      orderNumber: order!.orderNumber,
      userId: order!.userId,
      vendorId: order!.vendorId,
      orderStatus: order!.orderStatus,
      paymentStatus: order!.paymentStatus,
      paymentMode: order!.paymentMode,
      fulfillmentType: order!.fulfillmentType,
      totalAmount: order!.totalAmount,
      platformFee: order!.platformFee,
      disputeDeadlineAt: order!.disputeDeadlineAt?.toISOString() ?? null,
      createdAt: order!.createdAt.toISOString(),
    };
  }

  private serializeOrderDetail(
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
  ) {
    return {
      id: order.id,
      orderNumber: order.orderNumber,
      userId: order.userId,
      vendorId: order.vendorId,
      orderStatus: order.orderStatus,
      paymentStatus: order.paymentStatus,
      paymentMode: order.paymentMode,
      fulfillmentType: order.fulfillmentType,
      subtotal: order.subtotal,
      taxAmount: order.taxAmount,
      deliveryFee: order.deliveryFee,
      platformFee: order.platformFee,
      discountAmount: order.discountAmount,
      totalAmount: order.totalAmount,
      couponId: order.couponId,
      couponLabel: order.couponLabel,
      customerNotes: order.customerNotes,
      deliveryAddressSnapshot: order.deliveryAddressSnapshot,
      riderName: order.riderName,
      riderPhone: order.riderPhone,
      disputeDeadlineAt: order.disputeDeadlineAt?.toISOString() ?? null,
      acceptedAt: order.acceptedAt?.toISOString() ?? null,
      deliveredAt: order.deliveredAt?.toISOString() ?? null,
      completedAt: order.completedAt?.toISOString() ?? null,
      createdAt: order.createdAt.toISOString(),
    };
  }

  private async buildAuthResponse(user: {
    id: string;
    phone: string;
    role: AuthUser["role"];
  }) {
    const tokens = await this.issueTokens({
      id: user.id,
      phone: user.phone,
      role: user.role,
    });
    const fullUser = await this.repos.auth.findUserById(user.id);
    return {
      ...tokens,
      user: serializeUser(fullUser!),
    };
  }

  private async issueTokens(user: AuthUser) {
    const accessToken = await signAccessToken(this.config, user);
    const refreshToken = generateRefreshToken();
    const expiresAt = new Date(
      Date.now() + this.config.jwtRefreshTtlDays * 24 * 60 * 60 * 1000,
    );
    await this.repos.auth.createSession(
      user.id,
      hashValue(refreshToken),
      expiresAt,
    );
    return {
      accessToken,
      refreshToken,
      tokenType: "Bearer",
      expiresIn: this.config.jwtAccessTtlSeconds,
    };
  }
}
