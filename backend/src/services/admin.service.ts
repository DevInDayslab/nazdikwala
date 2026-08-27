import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { notFound, unprocessable } from "../utils/errors.js";
import { serializeUser } from "../utils/serializers.js";
import { verifyMsg91AccessToken } from "../utils/msg91.js";
import { toStoredPhone } from "../utils/phone.js";
import { signAccessToken } from "../utils/jwt.js";
import { generateRefreshToken, hashValue } from "../utils/crypto.js";

export class AdminService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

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
    const pendingVendors = await this.repos.vendor.listByVerificationStatus(
      "PENDING",
    );
    const pendingReports = await this.repos.report.listByStatus("PENDING");
    return {
      pendingVendorCount: pendingVendors.length,
      pendingReportCount: pendingReports.length,
    };
  }

  async listPendingVendors() {
    const vendors = await this.repos.vendor.listByVerificationStatus("PENDING");
    return vendors.map((vendor) => ({
      id: vendor.id,
      name: vendor.name,
      phone: vendor.phone,
      locality: vendor.locality,
      verificationStatus: vendor.verificationStatus,
      createdAt: vendor.createdAt.toISOString(),
    }));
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

  async listDisputedOrders() {
    const orders = await this.repos.order.listDisputedOrders();
    return orders.map((order) => ({
      id: order.id,
      orderNumber: order.orderNumber,
      userId: order.userId,
      vendorId: order.vendorId,
      orderStatus: order.orderStatus,
      paymentStatus: order.paymentStatus,
      disputeDeadlineAt: order.disputeDeadlineAt?.toISOString() ?? null,
      createdAt: order.createdAt.toISOString(),
    }));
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
}
