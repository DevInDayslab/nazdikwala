import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { PaymentService } from "./order.service.js";
import { notFound, unauthorized, unprocessable } from "../utils/errors.js";
import { serializeUser } from "../utils/serializers.js";
import { verifyMsg91AccessToken } from "../utils/msg91.js";
import { toStoredPhone } from "../utils/phone.js";
import { signAccessToken } from "../utils/jwt.js";
import { generateRefreshToken, hashValue } from "../utils/crypto.js";

const DEV_ADMIN_PHONE = "+911111111111";
const DEV_ADMIN_PASSWORD = "123456";

export class AdminService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly payment?: PaymentService,
  ) {}

  private async audit(
    adminUserId: string,
    action: string,
    entityType: string,
    entityId: string | undefined,
    beforeValue?: Record<string, unknown> | null,
    afterValue?: Record<string, unknown> | null,
    metadata?: Record<string, unknown> | null,
  ) {
    await this.repos.admin.createAuditLog({
      adminUserId,
      action,
      entityType,
      entityId,
      beforeValue: beforeValue ?? null,
      afterValue: afterValue ?? null,
      metadata: metadata ?? null,
    });
  }

  async loginWithMsg91(accessToken: string, phoneHint: string) {
    if (!this.config.msg91AuthKey) {
      throw unprocessable("MSG91 auth key is not configured");
    }

    const phone = await verifyMsg91AccessToken({
      accessToken,
      phoneHint,
      authKey: this.config.msg91AuthKey,
    });

    if (!this.config.adminPhones.includes(phone)) {
      throw unprocessable("Phone is not authorized for admin access");
    }

    return this.issueAdminSessionForPhone(phone);
  }

  async loginWithPassword(phoneHint: string, password: string) {
    if (this.config.apiEnv === "production") {
      throw unprocessable("Password login is not available in production");
    }

    const phone = toStoredPhone(phoneHint);
    if (phone !== DEV_ADMIN_PHONE || password !== DEV_ADMIN_PASSWORD) {
      throw unauthorized("Invalid phone or password");
    }

    return this.issueAdminSessionForPhone(phone);
  }

  private async issueAdminSessionForPhone(phone: string) {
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

    const refreshToken = generateRefreshToken();
    const refreshHash = hashValue(refreshToken);
    await this.repos.auth.createSession(
      user.id,
      refreshHash,
      new Date(
        Date.now() + this.config.jwtRefreshTtlDays * 24 * 60 * 60 * 1000,
      ),
    );

    const accessJwt = await signAccessToken(this.config, {
      id: user.id,
      phone: user.phone,
      role: user.role,
    });

    return {
      accessToken: accessJwt,
      refreshToken,
      user: serializeUser(user),
    };
  }

  async getDashboard() {
    const stats = await this.repos.admin.getDashboardStats();
    const notificationStats =
      await this.repos.adminNotificationCampaign.getStats();
    return {
      ...stats,
      notificationCampaignCount: notificationStats.totalCampaigns,
      notificationSentCount: notificationStats.totalSent,
      notificationFailedCount: notificationStats.totalFailed,
    };
  }

  async listUsers(input: {
    limit?: number;
    offset?: number;
    query?: string;
    role?: string;
    status?: string;
  }) {
    const [rows, total] = await Promise.all([
      this.repos.admin.listUsers(input),
      this.repos.admin.countUsers(input),
    ]);
    return {
      data: rows.map((user) => ({
        ...serializeUser(user),
        isActive: user.isActive,
        createdAt: user.createdAt.toISOString(),
      })),
      total,
    };
  }

  async getUser(userId: string) {
    const user = await this.repos.auth.findUserById(userId);
    if (!user) throw notFound("User not found");
    const orders = await this.repos.order.listForUser(userId, "all", 10);
    const reports = await this.repos.report.listByStatus();
    const userReports = reports.filter((r) => r.reporterUserId === userId);
    return {
      ...serializeUser(user),
      isActive: user.isActive,
      createdAt: user.createdAt.toISOString(),
      recentOrders: orders.map((o) => ({
        id: o.id,
        orderNumber: o.orderNumber,
        orderStatus: o.orderStatus,
        total: o.totalAmount,
        createdAt: o.createdAt.toISOString(),
      })),
      reportsFiled: userReports.length,
    };
  }

  async setUserActive(
    adminUserId: string,
    userId: string,
    isActive: boolean,
  ) {
    const user = await this.repos.auth.findUserById(userId);
    if (!user) throw notFound("User not found");
    const updated = await this.repos.admin.setUserActive(userId, isActive);
    await this.audit(
      adminUserId,
      isActive ? "user.unblock" : "user.block",
      "user",
      userId,
      { isActive: user.isActive },
      { isActive },
    );
    return { id: updated!.id, isActive: updated!.isActive };
  }

  async listVendors(input: {
    limit?: number;
    offset?: number;
    query?: string;
    status?: string;
  }) {
    const [rows, total] = await Promise.all([
      this.repos.admin.listVendors(input),
      this.repos.admin.countVendors(input),
    ]);
    return {
      data: rows.map((vendor) => this.serializeVendorSummary(vendor)),
      total,
    };
  }

  async listPendingVendors() {
    const vendors = await this.repos.vendor.listByVerificationStatus("PENDING");
    return vendors.map((vendor) => this.serializeVendorSummary(vendor));
  }

  async getVendor(vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");
    const [paymentProfile, hours, products, orders] = await Promise.all([
      this.repos.vendor.getPaymentProfile(vendorId),
      this.repos.vendor.getOperatingHours(vendorId),
      this.repos.vendor.listProducts(vendorId),
      this.repos.order.listForVendor(vendorId, "all", 10),
    ]);
    return {
      ...this.serializeVendorSummary(vendor),
      description: vendor.description,
      address: vendor.address,
      paymentProfile: paymentProfile
        ? {
            upiId: paymentProfile.upiId,
            paymentFlow: paymentProfile.paymentFlow,
            bankAccountName: null,
          }
        : null,
      operatingHours: hours,
      productCount: products.length,
      recentOrders: orders.map((o) => ({
        id: o.id,
        orderNumber: o.orderNumber,
        orderStatus: o.orderStatus,
        total: o.totalAmount,
        createdAt: o.createdAt.toISOString(),
      })),
    };
  }

  async updateVendorVerification(
    adminUserId: string,
    vendorId: string,
    status: "VERIFIED" | "REJECTED" | "SUSPENDED",
    notes?: string,
  ) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const updated = await this.repos.vendor.updateVerificationStatus(
      vendorId,
      status,
      notes,
    );
    await this.audit(
      adminUserId,
      `vendor.verification.${status.toLowerCase()}`,
      "vendor",
      vendorId,
      { verificationStatus: vendor.verificationStatus },
      { verificationStatus: status, notes },
    );
    return {
      id: updated!.id,
      verificationStatus: updated!.verificationStatus,
    };
  }

  async listDeliveryPartners(input: {
    limit?: number;
    offset?: number;
    query?: string;
    status?: string;
  }) {
    const rows = await this.repos.admin.listDeliveryPartners(input);
    return {
      data: rows.map((partner) => ({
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
    };
  }

  async getDeliveryPartner(partnerId: string) {
    const partner = await this.repos.delivery.findPartnerById(partnerId);
    if (!partner) throw notFound("Delivery partner not found");
    const deliveries = await this.repos.admin.listDeliveriesForPartner(partnerId);
    return {
      id: partner.id,
      userId: partner.userId,
      name: partner.name,
      phone: partner.phone,
      vehicleType: partner.vehicleType,
      verificationStatus: partner.verificationStatus,
      availabilityStatus: partner.availabilityStatus,
      cashInHand: partner.cashInHand,
      cashLimit: partner.cashLimit,
      deliveries: deliveries.map((row) => ({
        id: row.delivery.id,
        orderNumber: row.orderNumber,
        status: row.delivery.status,
        orderTotal: row.orderTotal,
        createdAt: row.delivery.createdAt.toISOString(),
      })),
    };
  }

  async updateDeliveryPartner(
    adminUserId: string,
    partnerId: string,
    input: {
      verificationStatus?: "PENDING" | "VERIFIED" | "REJECTED" | "SUSPENDED";
      availabilityStatus?: "ONLINE" | "OFFLINE" | "SUSPENDED";
      cashLimit?: string;
      name?: string;
    },
  ) {
    const partner = await this.repos.delivery.findPartnerById(partnerId);
    if (!partner) throw notFound("Delivery partner not found");
    const updated = await this.repos.admin.updateDeliveryPartner(partnerId, input);
    await this.audit(
      adminUserId,
      "delivery_partner.update",
      "delivery_partner",
      partnerId,
      {
        verificationStatus: partner.verificationStatus,
        availabilityStatus: partner.availabilityStatus,
        cashLimit: partner.cashLimit,
      },
      input as Record<string, unknown>,
    );
    return updated;
  }

  async listOrders(input: {
    limit?: number;
    offset?: number;
    query?: string;
    status?: string;
    paymentStatus?: string;
    paymentMode?: string;
    vendorId?: string;
    userId?: string;
  }) {
    const [rows, total] = await Promise.all([
      this.repos.admin.listOrders(input),
      this.repos.admin.countOrders(input),
    ]);
    return {
      data: rows.map((order) => this.serializeOrderSummary(order)),
      total,
    };
  }

  async getOrder(orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) throw notFound("Order not found");
    const [items, history, payment, refunds, vendor, customer] =
      await Promise.all([
        this.repos.order.listItems(orderId),
        this.repos.order.listStatusHistory(orderId),
        this.repos.payment.findLatestRazorpayPayment(orderId),
        this.repos.payment.listRefundsForOrder(orderId),
        this.repos.vendor.findById(order.vendorId),
        this.repos.auth.findUserById(order.userId),
      ]);
    const delivery = await this.repos.delivery.findCurrentDeliveryForOrder(orderId);
    return {
      ...this.serializeOrderSummary(order),
      items: items.map((item) => ({
        id: item.id,
        productName: item.productNameSnapshot,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        lineTotal: item.lineTotal,
      })),
      statusHistory: history.map((h) => ({
        fromStatus: h.fromStatus,
        toStatus: h.toStatus,
        reason: h.reason,
        createdAt: h.createdAt.toISOString(),
      })),
      payment: payment
        ? {
            id: payment.id,
            status: payment.status,
            provider: payment.provider,
            providerOrderId: payment.providerOrderId,
            providerPaymentId: payment.providerPaymentId,
          }
        : null,
      refunds,
      vendor: vendor
        ? { id: vendor.id, name: vendor.name, phone: vendor.phone }
        : null,
      customer: customer
        ? { id: customer.id, name: customer.name, phone: customer.phone }
        : null,
      delivery: delivery
        ? {
            id: delivery.id,
            status: delivery.status,
            deliveryPartnerId: delivery.deliveryPartnerId,
          }
        : null,
    };
  }

  async listDisputedOrders() {
    const orders = await this.repos.admin.listPaymentDisputedOrders();
    return orders.map((order) => this.serializeOrderSummary(order));
  }

  async resolveDisputedOrder(
    adminUserId: string,
    orderId: string,
    resolution: "confirm_payment" | "cancel_order",
    notes?: string,
  ) {
    const order = await this.repos.order.findById(orderId);
    if (!order) throw notFound("Order not found");
    if (order.paymentStatus !== "DISPUTED") {
      throw unprocessable("Order is not in disputed payment state");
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
      await this.audit(
        adminUserId,
        "order.dispute.confirm_payment",
        "order",
        orderId,
        { paymentStatus: order.paymentStatus },
        { paymentStatus: "VENDOR_PAYMENT_CONFIRMED", notes },
      );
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
    await this.audit(
      adminUserId,
      "order.dispute.cancel",
      "order",
      orderId,
      { orderStatus: order.orderStatus, paymentStatus: order.paymentStatus },
      { orderStatus: "CANCELLED", notes },
    );
    return {
      id: updated!.id,
      orderStatus: updated!.orderStatus,
      paymentStatus: updated!.paymentStatus,
      resolution,
    };
  }

  async initiateRefund(
    adminUserId: string,
    orderId: string,
    reason?: string,
  ) {
    if (!this.payment) {
      throw unprocessable("Refund service unavailable");
    }
    const order = await this.repos.order.findById(orderId);
    if (!order) throw notFound("Order not found");
    const refund = await this.payment.refundCapturedOrder(orderId, reason);
    await this.audit(
      adminUserId,
      "order.refund.initiate",
      "order",
      orderId,
      null,
      { reason, refundId: refund?.id },
    );
    return refund;
  }

  async listPayments(input: { limit?: number; offset?: number; status?: string }) {
    const rows = await this.repos.admin.listPayments(input);
    return {
      data: rows.map((row) => ({
        id: row.payment.id,
        orderId: row.payment.orderId,
        orderNumber: row.orderNumber,
        orderStatus: row.orderStatus,
        paymentMode: row.paymentMode,
        status: row.payment.status,
        provider: row.payment.provider,
        amount: row.payment.amount,
        createdAt: row.payment.createdAt.toISOString(),
      })),
    };
  }

  async listPaymentEvents(input: { limit?: number; offset?: number }) {
    const rows = await this.repos.admin.listPaymentEvents(input);
    return {
      data: rows.map((event) => ({
        id: event.id,
        externalId: event.externalId,
        provider: event.provider,
        eventType: event.eventType,
        orderId: event.orderId,
        createdAt: event.processedAt.toISOString(),
      })),
    };
  }

  async listRefunds(input: { limit?: number; offset?: number; status?: string }) {
    const rows = await this.repos.admin.listRefunds(input);
    return {
      data: rows.map((row) => ({
        id: row.refund.id,
        orderId: row.refund.orderId,
        orderNumber: row.orderNumber,
        amount: row.refund.amount,
        status: row.refund.status,
        provider: row.refund.provider,
        reason: row.refund.reason,
        createdAt: row.refund.createdAt.toISOString(),
      })),
    };
  }

  async listReports(status?: "PENDING" | "REVIEWING" | "RESOLVED" | "DISMISSED") {
    const rows = await this.repos.report.listByStatus(status);
    return rows.map((row) => ({
      id: row.id,
      reporterUserId: row.reporterUserId,
      vendorId: row.vendorId,
      productId: row.productId,
      orderId: row.orderId,
      reason: row.reason,
      details: row.details,
      status: row.status,
      adminNotes: row.adminNotes,
      createdAt: row.createdAt.toISOString(),
    }));
  }

  async resolveReport(
    adminUserId: string,
    reportId: string,
    status: "REVIEWING" | "RESOLVED" | "DISMISSED",
    adminNotes?: string,
  ) {
    const updated = await this.repos.report.updateStatus(
      reportId,
      status,
      adminNotes,
    );
    if (!updated) throw notFound("Report not found");
    await this.audit(
      adminUserId,
      `report.${status.toLowerCase()}`,
      "report",
      reportId,
      null,
      { status, adminNotes },
    );
    return {
      id: updated.id,
      status: updated.status,
      adminNotes: updated.adminNotes,
    };
  }

  async listAdCampaigns(input: {
    limit?: number;
    offset?: number;
    status?: string;
    vendorId?: string;
  }) {
    const rows = await this.repos.admin.listAdCampaigns(input);
    const data = await Promise.all(
      rows.map(async (row) => {
        const analytics = await this.repos.admin.getAdCampaignAnalytics(
          row.campaign.id,
        );
        return {
          id: row.campaign.id,
          vendorId: row.campaign.vendorId,
          vendorName: row.vendorName,
          name: row.campaign.name,
          status: row.campaign.status,
          budgetMinor: row.campaign.budgetMinor,
          spentMinor: row.campaign.spentMinor,
          bidAmountMinor: row.campaign.bidAmountMinor,
          startsAt: row.campaign.startsAt.toISOString(),
          endsAt: row.campaign.endsAt?.toISOString() ?? null,
          analytics,
        };
      }),
    );
    return { data };
  }

  async updateAdCampaignStatus(
    adminUserId: string,
    campaignId: string,
    status: "DRAFT" | "PENDING" | "ACTIVE" | "PAUSED" | "COMPLETED",
  ) {
    const campaign = await this.repos.ad.findCampaignById(campaignId);
    if (!campaign) throw notFound("Campaign not found");
    const updated = await this.repos.admin.updateAdCampaignStatus(
      campaignId,
      status,
    );
    await this.audit(
      adminUserId,
      `ad_campaign.${status.toLowerCase()}`,
      "ad_campaign",
      campaignId,
      { status: campaign.status },
      { status },
    );
    return updated;
  }

  async listCoupons(input: {
    limit?: number;
    offset?: number;
    query?: string;
    status?: string;
    fundingSource?: string;
  }) {
    const rows = await this.repos.admin.listCoupons(input);
    return {
      data: rows.map((row) => ({
        id: row.coupon.id,
        code: row.coupon.code,
        fundingSource: row.coupon.fundingSource,
        discountType: row.coupon.discountType,
        discountValue: row.coupon.discountValue,
        vendorName: row.vendorName,
        isActive: row.coupon.isActive,
        usageLimit: row.coupon.usageLimit,
        redemptionCount: row.redemptionCount,
        expiresAt: row.coupon.expiresAt?.toISOString() ?? null,
      })),
    };
  }

  async createPlatformCoupon(
    adminUserId: string,
    input: {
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
    },
  ) {
    const coupon = await this.repos.admin.createPlatformCoupon({
      ...input,
      startsAt: input.startsAt ? new Date(input.startsAt) : null,
      expiresAt: input.expiresAt ? new Date(input.expiresAt) : null,
    });
    await this.audit(
      adminUserId,
      "coupon.create",
      "coupon",
      coupon!.id,
      null,
      { code: input.code, fundingSource: "PLATFORM" },
    );
    return coupon;
  }

  async setCouponActive(
    adminUserId: string,
    couponId: string,
    isActive: boolean,
  ) {
    const updated = await this.repos.admin.setCouponActive(couponId, isActive);
    if (!updated) throw notFound("Coupon not found");
    await this.audit(
      adminUserId,
      isActive ? "coupon.activate" : "coupon.deactivate",
      "coupon",
      couponId,
      null,
      { isActive },
    );
    return updated;
  }

  async listMasterProducts(input: {
    limit?: number;
    offset?: number;
    query?: string;
    status?: string;
  }) {
    const rows = await this.repos.admin.listMasterProducts(input);
    return {
      data: rows.map((product) => ({
        id: product.id,
        name: product.name,
        brand: product.brand,
        categorySlug: product.categorySlug,
        barcode: product.barcode,
        suggestedMrp: product.suggestedMrp,
        isActive: product.isActive,
        imageUrl: product.imageUrl,
      })),
    };
  }

  async upsertMasterProduct(
    adminUserId: string,
    input: {
      id?: string;
      name: string;
      brand?: string;
      categorySlug?: string;
      barcode?: string;
      imageUrl?: string;
      description?: string;
      suggestedMrp?: string;
      isActive?: boolean;
    },
  ) {
    const product = await this.repos.admin.upsertMasterProduct(input);
    await this.audit(
      adminUserId,
      input.id ? "master_product.update" : "master_product.create",
      "master_product",
      product!.id,
      null,
      input as Record<string, unknown>,
    );
    return product;
  }

  async listCategories() {
    const rows = await this.repos.admin.listAllCategories();
    return rows.map((category) => ({
      id: category.id,
      name: category.name,
      slug: category.slug,
      description: category.description,
      icon: category.icon,
      imageUrl: category.imageUrl,
      vendorKind: category.vendorKind,
      parentId: category.parentId,
      isActive: category.isActive,
    }));
  }

  async upsertCategory(
    adminUserId: string,
    input: {
      id?: string;
      name: string;
      slug: string;
      description?: string;
      icon?: string;
      imageUrl?: string;
      vendorKind?: "SHOP" | "SERVICE_PROVIDER";
      parentId?: string;
      isActive?: boolean;
    },
  ) {
    const category = await this.repos.admin.upsertCategory(input);
    await this.audit(
      adminUserId,
      input.id ? "category.update" : "category.create",
      "category",
      category!.id,
      null,
      input as Record<string, unknown>,
    );
    return category;
  }

  async listJobs(input: {
    limit?: number;
    offset?: number;
    query?: string;
    status?: string;
  }) {
    const rows = await this.repos.admin.listJobs(input);
    return {
      data: rows.map((row) => ({
        id: row.job.id,
        title: row.job.title,
        vendorName: row.vendorName,
        status: row.job.status,
        location: row.job.location,
        salaryMin: row.job.salaryMin,
        salaryMax: row.job.salaryMax,
        isBoosted: row.job.isBoosted,
        createdAt: row.job.createdAt.toISOString(),
      })),
    };
  }

  async updateJobStatus(
    adminUserId: string,
    jobId: string,
    status: "ACTIVE" | "PAUSED" | "FILLED" | "EXPIRED",
  ) {
    const job = await this.repos.jobs.findById(jobId);
    if (!job) throw notFound("Job not found");
    const updated = await this.repos.admin.updateJobStatus(jobId, status);
    await this.audit(
      adminUserId,
      `job.${status.toLowerCase()}`,
      "job",
      jobId,
      { status: job.status },
      { status },
    );
    return updated;
  }

  async listServices(input: {
    limit?: number;
    offset?: number;
    query?: string;
  }) {
    const rows = await this.repos.admin.listServices(input);
    return {
      data: rows.map((row) => ({
        id: row.service.id,
        name: row.service.name,
        vendorName: row.vendorName,
        price: row.service.price,
        isAvailable: row.service.isAvailable,
        isActive: row.service.isActive,
      })),
    };
  }

  async listWhatsAppEvents(input: { limit?: number; offset?: number }) {
    const rows = await this.repos.admin.listWhatsAppEvents(input);
    return {
      data: rows.map((event) => ({
        id: event.id,
        externalId: event.externalId,
        eventType: event.eventType,
        orderId: event.orderId,
        vendorId: event.vendorId,
        processedAt: event.processedAt?.toISOString() ?? null,
        createdAt: event.createdAt.toISOString(),
      })),
    };
  }

  async listSettings() {
    const stored = await this.repos.admin.listSettings();
    return stored.map((row) => ({
      key: row.key,
      value: row.value,
      description: row.description,
      updatedAt: row.updatedAt.toISOString(),
    }));
  }

  async updateSetting(
    adminUserId: string,
    key: string,
    value: unknown,
    description?: string,
  ) {
    const existing = await this.repos.admin.getSetting(key);
    const updated = await this.repos.admin.upsertSetting({
      key,
      value,
      description,
      updatedByUserId: adminUserId,
    });
    await this.audit(
      adminUserId,
      "settings.update",
      "platform_setting",
      key,
      existing ? { value: existing.value } : null,
      { value },
    );
    return updated;
  }

  async listAuditLogs(input: {
    limit?: number;
    offset?: number;
    query?: string;
    action?: string;
    entityType?: string;
  }) {
    const rows = await this.repos.admin.listAuditLogs(input);
    return {
      data: rows.map((row) => ({
        id: row.log.id,
        action: row.log.action,
        entityType: row.log.entityType,
        entityId: row.log.entityId,
        beforeValue: row.log.beforeValue,
        afterValue: row.log.afterValue,
        metadata: row.log.metadata,
        adminName: row.adminName,
        adminPhone: row.adminPhone,
        createdAt: row.log.createdAt.toISOString(),
      })),
    };
  }

  private serializeVendorSummary(vendor: {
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
    createdAt: Date;
    vendorKind?: string;
    categoryId?: string | null;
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
      completedOrdersCount: vendor.completedOrdersCount,
      isSponsored: vendor.isSponsored,
      vendorKind: vendor.vendorKind,
      categoryId: vendor.categoryId,
      createdAt: vendor.createdAt.toISOString(),
    };
  }

  private serializeOrderSummary(order: {
    id: string;
    orderNumber: string;
    userId: string;
    vendorId: string;
    orderStatus: string;
    paymentStatus: string;
    paymentMode: string;
    totalAmount: string;
    subtotal: string;
    deliveryFee: string;
    fulfillmentType: string;
    disputeDeadlineAt?: Date | null;
    createdAt: Date;
    expiresAt?: Date | null;
  }) {
    return {
      id: order.id,
      orderNumber: order.orderNumber,
      userId: order.userId,
      vendorId: order.vendorId,
      orderStatus: order.orderStatus,
      paymentStatus: order.paymentStatus,
      paymentMode: order.paymentMode,
      total: order.totalAmount,
      subtotal: order.subtotal,
      deliveryFee: order.deliveryFee,
      fulfillmentType: order.fulfillmentType,
      disputeDeadlineAt: order.disputeDeadlineAt?.toISOString() ?? null,
      expiresAt: order.expiresAt?.toISOString() ?? null,
      createdAt: order.createdAt.toISOString(),
    };
  }
}
