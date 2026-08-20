import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import {
  badRequest,
  conflict,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { generateOrderNumber } from "../utils/crypto.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  serializeOrderDetail,
  serializeOrderSummary,
} from "../utils/serializers.js";

export class OrderService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async listOrders(
    userId: string,
    status: "active" | "past" | "all",
    limit: number,
  ) {
    const orders = await this.repos.order.listForUser(userId, status, limit);
    const result = [];
    for (const order of orders) {
      const vendor = await this.repos.vendor.findById(order.vendorId);
      result.push(serializeOrderSummary(order, vendor?.name));
    }
    return result;
  }

  async getOrder(userId: string, orderId: string) {
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");

    const vendor = await this.repos.vendor.findById(order.vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const items = await this.repos.order.listItems(orderId);
    return serializeOrderDetail(order, items, vendor);
  }

  async createOrder(
    userId: string,
    input: {
      vendorId: string;
      fulfillmentType: "SELF_PICKUP" | "VENDOR_DELIVERY" | "PARTNER_DELIVERY";
      paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
      customerAddressId?: string;
      customerNotes?: string;
      couponCode?: string;
      fastDelivery?: boolean;
    },
    idempotencyKey?: string,
  ) {
    if (idempotencyKey) {
      const existing = await this.repos.order.getIdempotency(idempotencyKey);
      if (existing?.responseBody) {
        return JSON.parse(existing.responseBody);
      }
    }

    const vendor = await this.repos.vendor.findById(input.vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const paymentProfile = await this.repos.vendor.getPaymentProfile(
      input.vendorId,
    );

    const cart = await this.repos.cart.findActiveCart(userId);
    if (!cart || cart.vendorId !== input.vendorId) {
      throw badRequest("Cart is empty for this vendor");
    }

    const cartItems = await this.repos.cart.findCartItems(cart.id);
    if (cartItems.length === 0) {
      throw badRequest("Cart is empty");
    }

    let deliveryAddressSnapshot: string | undefined;
    if (input.fulfillmentType === "VENDOR_DELIVERY" || input.fulfillmentType === "PARTNER_DELIVERY") {
      if (!input.customerAddressId) {
        throw badRequest("Delivery address is required");
      }
      const address = await this.repos.user.getAddress(
        userId,
        input.customerAddressId,
      );
      if (!address) throw badRequest("Invalid delivery address");
      deliveryAddressSnapshot = [
        address.addressLine,
        address.landmark,
        address.city,
        address.postalCode,
      ]
        .filter(Boolean)
        .join(", ");
    }

    let subtotalMinor = 0;
    const orderLineItems = [];

    for (const cartItem of cartItems) {
      const product = await this.repos.product.findById(cartItem.productId);
      if (!product) continue;

      const unitPriceMinor = toMinorUnits(parseNumeric(cartItem.unitPrice));
      const mrpMinor = toMinorUnits(parseNumeric(product.mrp));
      const lineTotalMinor = unitPriceMinor * cartItem.quantity;
      subtotalMinor += lineTotalMinor;

      orderLineItems.push({
        productId: product.id,
        productNameSnapshot: product.name,
        quantity: cartItem.quantity,
        unitPrice: fromMinorUnits(unitPriceMinor),
        mrp: fromMinorUnits(mrpMinor),
        discountAmount: "0.00",
        taxAmount: "0.00",
        lineTotal: fromMinorUnits(lineTotalMinor),
        isVeg: product.isVeg ? 1 : 0,
      });
    }

    let deliveryFeeMinor = 0;
    if (input.fulfillmentType === "VENDOR_DELIVERY") {
      deliveryFeeMinor = toMinorUnits(parseNumeric(vendor.deliveryFee));
      if (input.fastDelivery && vendor.supportsFastDelivery) {
        deliveryFeeMinor += toMinorUnits(
          parseNumeric(vendor.fastDeliverySurcharge),
        );
      }
    }

    let discountMinor = 0;
    let couponId: string | undefined;
    let couponLabel: string | undefined;

    if (input.couponCode) {
      const couponResult = await this.validateCouponInternal(
        userId,
        input.couponCode,
        input.vendorId,
        subtotalMinor,
        input.paymentMode,
      );
      discountMinor = couponResult.discountMinor;
      couponId = couponResult.couponId;
      couponLabel = couponResult.label;
    }

    const platformFeeMinor = 0;
    const taxMinor = 0;
    const totalMinor =
      subtotalMinor + deliveryFeeMinor + platformFeeMinor + taxMinor - discountMinor;

    if (totalMinor <= 0) {
      throw unprocessable("Order total must be positive");
    }

    const isDirectUpi =
      paymentProfile?.paymentFlow === "DIRECT_UPI" ||
      input.paymentMode === "DIRECT_UPI";

    const orderStatus = isDirectUpi
      ? "PENDING_VENDOR_ACCEPTANCE"
      : "INITIATED";

    const paymentStatus =
      input.paymentMode === "COD" ? "PENDING" : "PENDING";

    const expiresAt =
      isDirectUpi
        ? new Date(Date.now() + 5 * 60 * 1000)
        : undefined;

    const order = await this.repos.order.createOrder({
      orderNumber: generateOrderNumber(),
      userId,
      vendorId: input.vendorId,
      paymentMode: input.paymentMode,
      fulfillmentType: input.fulfillmentType,
      subtotal: fromMinorUnits(subtotalMinor),
      taxAmount: fromMinorUnits(taxMinor),
      deliveryFee: fromMinorUnits(deliveryFeeMinor),
      platformFee: fromMinorUnits(platformFeeMinor),
      discountAmount: fromMinorUnits(discountMinor),
      totalAmount: fromMinorUnits(totalMinor),
      couponId,
      couponLabel,
      customerAddressId: input.customerAddressId,
      deliveryAddressSnapshot,
      customerNotes: input.customerNotes,
      expiresAt,
      fastDelivery: input.fastDelivery ? 1 : 0,
      orderStatus,
      paymentStatus,
      items: orderLineItems,
    });

    await this.repos.cart.replaceCart(userId, input.vendorId, []);

    if (couponId && discountMinor > 0) {
      await this.repos.coupon.createRedemption({
        couponId,
        userId,
        orderId: order.id,
        discountAmount: fromMinorUnits(discountMinor),
      });
    }

    await this.repos.notification.create({
      userId,
      type: "ORDER_UPDATE",
      title: "Order placed",
      body: `Your order ${order.orderNumber} has been placed.`,
      data: { orderId: order.id },
    });

    const response = {
      order: await this.getOrder(userId, order.id),
      actions: this.buildActions(order, paymentProfile),
    };

    if (idempotencyKey) {
      await this.repos.order.saveIdempotency(
        idempotencyKey,
        userId,
        "order",
        order.id,
        JSON.stringify(response),
      );
    }

    return response;
  }

  async createReview(
    userId: string,
    orderId: string,
    rating: number,
    comment?: string,
  ) {
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");

    if (
      !["DELIVERED", "COMPLETED"].includes(order.orderStatus)
    ) {
      throw unprocessable("Order is not eligible for review");
    }

    const existing = await this.repos.order.findReviewForOrder(orderId);
    if (existing) throw conflict("Review already submitted");

    const review = await this.repos.order.createReview({
      orderId,
      userId,
      vendorId: order.vendorId,
      rating,
      comment,
    });

    return {
      id: review.id,
      rating: review.rating,
      comment: review.comment,
      createdAt: review.createdAt.toISOString(),
    };
  }

  private buildActions(
    order: { orderStatus: string; paymentMode: string },
    paymentProfile: { paymentFlow: string; upiId: string | null } | null,
  ) {
    const actions: string[] = ["view_order"];
    if (order.orderStatus === "PENDING_VENDOR_ACCEPTANCE") {
      actions.push("await_vendor_acceptance");
    }
    if (
      order.paymentMode === "RAZORPAY" &&
      order.orderStatus === "INITIATED"
    ) {
      actions.push("pay_now");
    }
    if (
      paymentProfile?.paymentFlow === "DIRECT_UPI" &&
      order.orderStatus === "CONFIRMED"
    ) {
      actions.push("view_upi_instructions");
    }
    return actions;
  }

  private async validateCouponInternal(
    userId: string,
    code: string,
    vendorId: string,
    subtotalMinor: number,
    paymentMode: string,
  ) {
    const coupon = await this.repos.coupon.findByCode(code);
    if (!coupon || !(await this.repos.coupon.isCouponValid(coupon))) {
      throw badRequest("Invalid or expired coupon");
    }

    if (
      coupon.fundingSource === "PLATFORM" &&
      paymentMode === "DIRECT_UPI"
    ) {
      throw unprocessable(
        "Platform coupons cannot be applied to direct UPI orders",
      );
    }

    const minOrder = coupon.minimumOrderValue
      ? toMinorUnits(parseNumeric(coupon.minimumOrderValue))
      : 0;
    if (subtotalMinor < minOrder) {
      throw unprocessable("Order value is below coupon minimum");
    }

    if (coupon.perUserLimit) {
      const count = await this.repos.coupon.countUserRedemptions(
        coupon.id,
        userId,
      );
      if (count >= coupon.perUserLimit) {
        throw unprocessable("Coupon usage limit reached");
      }
    }

    let discountMinor = 0;
    if (coupon.discountType === "PERCENTAGE") {
      discountMinor = Math.round(
        subtotalMinor * (parseNumeric(coupon.discountValue) / 100),
      );
      const maxDiscount = coupon.maximumDiscount
        ? toMinorUnits(parseNumeric(coupon.maximumDiscount))
        : null;
      if (maxDiscount != null) {
        discountMinor = Math.min(discountMinor, maxDiscount);
      }
    } else if (coupon.discountType === "FIXED_AMOUNT") {
      discountMinor = toMinorUnits(parseNumeric(coupon.discountValue));
    }

    discountMinor = Math.min(discountMinor, subtotalMinor);

    return {
      couponId: coupon.id,
      discountMinor,
      label: coupon.label ?? coupon.code,
    };
  }
}

export class CouponService {
  constructor(private readonly repos: Repositories) {}

  async validate(input: {
    userId: string;
    code: string;
    vendorId: string;
    subtotalMinor: number;
    paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
  }) {
    const coupon = await this.repos.coupon.findByCode(input.code);
    if (!coupon || !(await this.repos.coupon.isCouponValid(coupon))) {
      throw badRequest("Invalid or expired coupon");
    }

    if (
      coupon.fundingSource === "PLATFORM" &&
      input.paymentMode === "DIRECT_UPI"
    ) {
      throw unprocessable(
        "Platform coupons cannot be applied to direct UPI orders",
      );
    }

    const minOrder = coupon.minimumOrderValue
      ? toMinorUnits(parseNumeric(coupon.minimumOrderValue))
      : 0;
    if (input.subtotalMinor < minOrder) {
      throw unprocessable("Order value is below coupon minimum");
    }

    let discountMinor = 0;
    if (coupon.discountType === "PERCENTAGE") {
      discountMinor = Math.round(
        input.subtotalMinor * (parseNumeric(coupon.discountValue) / 100),
      );
      const maxDiscount = coupon.maximumDiscount
        ? toMinorUnits(parseNumeric(coupon.maximumDiscount))
        : null;
      if (maxDiscount != null) {
        discountMinor = Math.min(discountMinor, maxDiscount);
      }
    } else if (coupon.discountType === "FIXED_AMOUNT") {
      discountMinor = toMinorUnits(parseNumeric(coupon.discountValue));
    } else if (coupon.discountType === "FREE_DELIVERY") {
      discountMinor = 0;
    }

    discountMinor = Math.min(discountMinor, input.subtotalMinor);

    return {
      valid: true,
      code: coupon.code,
      label: coupon.label ?? coupon.code,
      discountMinor,
      discountType: coupon.discountType,
    };
  }
}

export class PaymentService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async createRazorpayOrder(userId: string, orderId: string) {
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");

    if (order.paymentMode !== "RAZORPAY") {
      throw unprocessable("Order does not use Razorpay");
    }

    const amountMinor = toMinorUnits(parseNumeric(order.totalAmount));
    const providerOrderId = `rzp_order_${order.id.replace(/-/g, "").slice(0, 20)}`;

    await this.repos.order.createPayment({
      orderId: order.id,
      provider: "RAZORPAY",
      paymentMode: "RAZORPAY",
      amount: order.totalAmount,
      providerOrderId,
      status: "PENDING",
    });

    return {
      orderId: order.id,
      razorpayOrderId: providerOrderId,
      amountMinor,
      currency: "INR",
      keyId: this.config.razorpay.keyId || "rzp_test_placeholder",
    };
  }

  async getDirectUpiInstructions(userId: string, orderId: string) {
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");

    if (order.paymentMode !== "DIRECT_UPI") {
      throw unprocessable("Order does not use direct UPI");
    }

    if (
      !["CONFIRMED", "PENDING_VENDOR_ACCEPTANCE"].includes(order.orderStatus)
    ) {
      throw unprocessable("UPI instructions are not available yet");
    }

    const profile = await this.repos.vendor.getPaymentProfile(order.vendorId);
    if (!profile?.upiId) {
      throw unprocessable("Vendor UPI is not configured");
    }

    return {
      orderId: order.id,
      upiId: profile.upiId,
      upiQrUrl: profile.upiQrUrl,
      amountMinor: toMinorUnits(parseNumeric(order.totalAmount)),
      currency: "INR",
    };
  }
}

export class NotificationService {
  constructor(private readonly repos: Repositories) {}

  async list(userId: string) {
    const notifications = await this.repos.notification.listForUser(userId);
    return notifications.map((n) => ({
      id: n.id,
      type: n.type,
      title: n.title,
      body: n.body,
      data: n.data,
      readAt: n.readAt?.toISOString() ?? null,
      createdAt: n.createdAt.toISOString(),
    }));
  }

  async markRead(userId: string, notificationId: string) {
    const notification = await this.repos.notification.markRead(
      notificationId,
      userId,
    );
    if (!notification) throw notFound("Notification not found");
    return {
      id: notification.id,
      readAt: notification.readAt?.toISOString(),
    };
  }
}
