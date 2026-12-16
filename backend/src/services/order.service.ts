import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import type { WhatsAppService } from "./whatsapp.service.js";
import { DeliveryService } from "./delivery.service.js";
import {
  canCustomerCancel,
  canStartFulfillment,
  canVendorTransition,
  DIRECT_UPI_DISPUTE_RESOLUTION_WINDOW_MS,
  DIRECT_UPI_VENDOR_CONFIRM_WINDOW_MS,
  isCustomerMarkedPaid,
  isTerminalStatus,
  isVendorPaymentConfirmed,
  orderNeedsPreparationFromLines,
  requiresPaymentBeforeFulfillment,
  UNPAID_PAYMENT_DEADLINE_MS,
  vendorNeedsPreparation,
} from "../domain/order-state-machine.js";
import {
  badRequest,
  conflict,
  forbidden,
  notFound,
  isPgUniqueViolation,
  unprocessable,
} from "../utils/errors.js";
import { generateOrderNumber } from "../utils/crypto.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  serializeOrderDetail,
  serializeOrderSummary,
  serializeShopCustomerDistance,
} from "../utils/serializers.js";
import { serializeVendorOrdersForList } from "./vendor-order-list.js";
import { publishVendorOrderEvent } from "../realtime/vendor-ops-hub.js";
import { buildUpiPayDeepLink } from "../utils/upi.js";
import {
  createRazorpayProviderOrder,
  createRazorpayRefund,
  fetchRazorpayPayment,
  isRazorpayConfigured,
  razorpayRemotePaymentConfirmsOrder,
  verifyRazorpayPaymentSignature,
  verifyRazorpayWebhookSignature,
} from "../utils/razorpay.js";

const ACCEPTANCE_WINDOW_MS = 5 * 60 * 1000;

function orderIdempotencyStorageKey(userId: string, key: string) {
  return `order:${userId}:${key}`;
}

function vendorFulfillmentLabel(
  fulfillmentType: "SELF_PICKUP" | "VENDOR_DELIVERY" | "PARTNER_DELIVERY",
) {
  switch (fulfillmentType) {
    case "SELF_PICKUP":
      return "Self-pickup";
    case "PARTNER_DELIVERY":
      return "Nazdikwala delivery";
    default:
      return "Merchant delivery";
  }
}

function vendorNewOrderPushBody(
  fulfillmentType: "SELF_PICKUP" | "VENDOR_DELIVERY" | "PARTNER_DELIVERY",
) {
  switch (fulfillmentType) {
    case "SELF_PICKUP":
      return "New self-pickup order. Tap to review.";
    case "PARTNER_DELIVERY":
      return "New Nazdikwala delivery order. Tap to review.";
    default:
      return "New merchant delivery order. Tap to review.";
  }
}

export class OrderService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly deps?: {
      notify?: NotificationDispatchService;
      whatsapp?: WhatsAppService;
      payment?: PaymentService;
      integrationOrder?: Pick<
        import("./integration-order-bridge.service.js").IntegrationOrderBridgeService,
        "onOrderChanged" | "kickOutbox" | "persistOutboxForOrderTx"
      >;
    },
  ) {}

  private notifyIntegration(orderId: string) {
    const task = this.deps?.integrationOrder?.onOrderChanged(orderId);
    if (!task) {
      return;
    }
    this.fireAndForget(task, "Billing Baba order bridge failed", orderId);
  }

  private async notifyUser(input: {
    userId: string;
    type: "ORDER_UPDATE" | "RESTOCK" | "PROMOTION" | "JOB" | "BOOKING" | "SYSTEM";
    title: string;
    body: string;
    data?: Record<string, unknown>;
    whatsapp?: {
      phone: string;
      text: string;
      orderId?: string;
      vendorId?: string;
    };
  }) {
    if (this.deps?.notify) {
      await this.deps.notify.notify(input);
      return;
    }
    await this.repos.notification.create(input);
  }

  private async needsPreparationForVendor(vendor: {
    categoryId: string | null;
  } | null) {
    if (!vendor?.categoryId) return true;
    const category = await this.repos.vendor.findCategoryById(vendor.categoryId);
    return vendorNeedsPreparation(category?.slug);
  }

  private async needsPreparationForOrder(
    orderId: string,
    vendor: { categoryId: string | null } | null,
  ) {
    const items = await this.repos.order.listItems(orderId);
    if (items.length > 0) {
      return orderNeedsPreparationFromLines(
        items.map((item) => ({
          requiresPreparation: item.requiresPreparation,
        })),
      );
    }
    return this.needsPreparationForVendor(vendor);
  }

  private fireAndForget(task: Promise<unknown>, label: string, orderId: string) {
    void task.catch((error) => {
      console.error(label, { orderId, error });
    });
  }

  async listOrders(
    userId: string,
    status: "active" | "past" | "all",
    limit: number,
  ) {
    await this.expireStaleOrdersForUser(userId);
    const orders = await this.repos.order.listForUser(userId, status, limit);
    if (orders.length === 0) return [];

    const orderIds = orders.map((order) => order.id);
    const itemRows = await this.repos.order.listItemsForOrderIds(orderIds);
    const itemsByOrderId = new Map<string, typeof itemRows>();
    for (const item of itemRows) {
      const list = itemsByOrderId.get(item.orderId) ?? [];
      list.push(item);
      itemsByOrderId.set(item.orderId, list);
    }

    const vendorEntries: Array<
      [
        string,
        NonNullable<Awaited<ReturnType<Repositories["vendor"]["findById"]>>>,
      ]
    > = [];
    for (const vendorId of [...new Set(orders.map((order) => order.vendorId))]) {
      const vendor = await this.repos.vendor.findById(vendorId);
      if (vendor) vendorEntries.push([vendorId, vendor]);
    }
    const vendorById = new Map(vendorEntries);

    const vendorPrepById = new Map(
      await Promise.all(
        [...vendorById.entries()].map(async ([vendorId, vendor]) => [
          vendorId,
          await this.needsPreparationForVendor(vendor),
        ] as const),
      ),
    );

    return orders.map((order) => {
      const vendor = vendorById.get(order.vendorId);
      const items = itemsByOrderId.get(order.id) ?? [];
      const needsPreparation =
        items.length > 0
          ? orderNeedsPreparationFromLines(
              items.map((item) => ({
                requiresPreparation: item.requiresPreparation,
              })),
            )
          : (vendorPrepById.get(order.vendorId) ?? true);
      return serializeOrderSummary(order, vendor?.name, {
        needsPreparation,
        itemCount: items.reduce((sum, item) => sum + Number(item.quantity), 0),
      });
    });
  }

  async getOrder(userId: string, orderId: string, opts?: { vendorId?: string }) {
    await this.expireOrderIfNeeded(orderId);
    await this.escalateDirectUpiIfNeeded(orderId);

    const order = opts?.vendorId
      ? await this.repos.order.findByIdForVendor(orderId, opts.vendorId)
      : await this.repos.order.findByIdForUser(orderId, userId);

    if (!order) {
      // Allow vendor owner to read their order via user session without vendorId query.
      const asOwner = await this.repos.order.findById(orderId);
      if (
        asOwner &&
        (await this.userOwnsVendor(userId, asOwner.vendorId))
      ) {
        return this.serializeOrderForViewer(asOwner, userId);
      }
      throw notFound("Order not found");
    }

    return this.serializeOrderForViewer(order, userId);
  }

  private async userOwnsVendor(userId: string, vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    return Boolean(vendor?.ownerUserId && vendor.ownerUserId === userId);
  }

  private async assertVendorOwnership(userId: string, vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) {
      throw forbidden("You do not have access to this vendor");
    }
    if (!vendor.ownerUserId) {
      if (this.config.apiEnv === "production") {
        throw forbidden("You do not have access to this vendor");
      }
      return;
    }
    if (vendor.ownerUserId !== userId) {
      throw forbidden("You do not have access to this vendor");
    }
  }

  async listOrdersForVendor(
    userId: string,
    status: "pending" | "active" | "completed" | "all",
    limit: number,
  ) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }

    const orders = await this.repos.order.listForVendor(vendor.id, status, limit);

    return serializeVendorOrdersForList(this.repos, vendor, orders);
  }

  private async shopCustomerDistance(
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
    vendor: NonNullable<Awaited<ReturnType<Repositories["vendor"]["findById"]>>>,
  ) {
    if (!order.customerAddressId) return null;
    const address = await this.repos.user.getAddress(
      order.userId,
      order.customerAddressId,
    );
    return serializeShopCustomerDistance(vendor, address);
  }

  private async serializeVendorOrderMutation(
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
    userId: string,
  ) {
    return this.serializeOrderForViewer(order, userId);
  }

  async assignRider(
    vendorId: string,
    orderId: string,
    userId: string,
    riderName: string,
    riderPhone: string,
  ) {
    await this.assertVendorOwnership(userId, vendorId);
    const order = await this.repos.order.findByIdForVendor(orderId, vendorId);
    if (!order) throw notFound("Order not found");

    const updated = await this.repos.order.updateRider(
      orderId,
      riderName.trim(),
      riderPhone.trim(),
    );
    if (!updated) throw notFound("Order not found");
    await this.repos.vendor.upsertDeliveryContact(
      vendorId,
      riderName,
      riderPhone,
    );
    publishVendorOrderEvent("order.updated", updated);

    return this.serializeVendorOrderMutation(updated, userId);
  }

  private async serializeOrderForViewer(
    order: NonNullable<
      Awaited<ReturnType<Repositories["order"]["findById"]>>
    >,
    userId: string,
  ) {
    const [
      vendor,
      items,
      customer,
      timeline,
      paymentProfile,
      payments,
      delivery,
      refunds,
      disputes,
      review,
    ] = await Promise.all([
      this.repos.vendor.findById(order.vendorId),
      this.repos.order.listItems(order.id),
      this.repos.user.getById(order.userId),
      this.repos.order.listStatusHistory(order.id),
      this.repos.vendor.getPaymentProfile(order.vendorId),
      this.repos.order.listPayments(order.id),
      new DeliveryService(
        this.repos,
        this.config,
        this.deps?.notify,
      ).getOrderDelivery(order.id),
      this.repos.payment.listRefundsForOrder(order.id),
      this.repos.payment.listDisputesForOrder(order.id),
      this.repos.order.findReviewForOrder(order.id),
    ]);
    if (!vendor) throw notFound("Vendor not found");

    const latestDirectUpi = payments.find((p) => p.paymentMode === "DIRECT_UPI");
    const [screenshotAsset, distance] = await Promise.all([
      latestDirectUpi?.screenshotAssetId
        ? this.repos.media.findById(latestDirectUpi.screenshotAssetId)
        : Promise.resolve(null),
      this.shopCustomerDistance(order, vendor),
    ]);

    const screenshot = screenshotAsset
      ? {
          assetId: screenshotAsset.id,
          url: screenshotAsset.url,
          mimeType: screenshotAsset.mimeType,
          status: screenshotAsset.status,
        }
      : null;

    const needsPreparation = orderNeedsPreparationFromLines(
      items.map((item) => ({
        requiresPreparation: item.requiresPreparation,
      })),
      await this.needsPreparationForVendor(vendor),
    );

    return serializeOrderDetail(order, items, vendor, {
      customer,
      timeline,
      actions: this.buildActions(order, paymentProfile),
      paymentConfirmation: latestDirectUpi
        ? {
            status: latestDirectUpi.status,
            screenshotAssetId: latestDirectUpi.screenshotAssetId,
            screenshot,
            claimedAt: latestDirectUpi.createdAt.toISOString(),
            capturedAt: latestDirectUpi.capturedAt?.toISOString() ?? null,
          }
        : null,
      viewerUserId: userId,
      delivery,
      refunds: refunds.map((refund) => ({
        id: refund.id,
        amount: refund.amount,
        status: refund.status,
        provider: refund.provider,
        reason: refund.reason,
        createdAt: refund.createdAt.toISOString(),
      })),
      disputes: disputes.map((dispute) => ({
        id: dispute.id,
        status: dispute.status,
        reason: dispute.reason,
        resolutionNotes: dispute.resolutionNotes,
        createdAt: dispute.createdAt.toISOString(),
      })),
      ...(distance ?? {}),
      needsPreparation,
      rating: review?.rating ?? null,
    });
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
    const storedIdempotencyKey = idempotencyKey
      ? orderIdempotencyStorageKey(userId, idempotencyKey)
      : undefined;
    if (storedIdempotencyKey) {
      const cached = await this.readCreateOrderIdempotency(
        userId,
        storedIdempotencyKey,
      );
      if (cached) return cached;
    }

    const [vendor, paymentProfile, cart] = await Promise.all([
      this.repos.vendor.findVerifiedById(input.vendorId),
      this.repos.vendor.getPaymentProfile(input.vendorId),
      this.repos.cart.findActiveCart(userId, input.vendorId),
    ]);
    if (!vendor) throw notFound("Vendor not found");
    if (vendor.vendorKind !== "SHOP") {
      throw forbidden("Orders are only supported for shop vendors");
    }
    const needsPrepPromise = this.needsPreparationForVendor(vendor);
    if (!cart) {
      throw badRequest("Cart is empty for this vendor");
    }

    const cartItems = await this.repos.cart.findCartItems(cart.id);
    if (cartItems.length === 0) {
      throw badRequest("Cart is empty");
    }

    if (input.fulfillmentType === "SELF_PICKUP") {
      // pickup only
    } else if (input.fulfillmentType === "VENDOR_DELIVERY") {
      if (!vendor.supportsDelivery) {
        throw unprocessable("This shop does not offer delivery");
      }
    } else if (input.fulfillmentType === "PARTNER_DELIVERY") {
      if (!vendor.supportsDelivery) {
        throw unprocessable("Delivery is not available for this shop");
      }
    }

    let deliveryAddressSnapshot: string | undefined;
    let deliveryAddressForDistance: Awaited<
      ReturnType<Repositories["user"]["getAddress"]>
    > | undefined;
    if (
      input.fulfillmentType === "VENDOR_DELIVERY" ||
      input.fulfillmentType === "PARTNER_DELIVERY"
    ) {
      if (!input.customerAddressId) {
        throw badRequest("Delivery address is required");
      }
      const address = await this.repos.user.getAddress(
        userId,
        input.customerAddressId,
      );
      if (!address) throw badRequest("Invalid delivery address");
      deliveryAddressForDistance = address;
      deliveryAddressSnapshot = [
        address.addressLine,
        address.landmark,
        address.city,
        address.postalCode,
      ]
        .filter(Boolean)
        .join(", ");
    }

    const productRows = await this.repos.catalog.findProductsWithInventory(
      cartItems.map((item) => item.productId),
    );

    let subtotalMinor = 0;
    const orderLineItems = [];

    for (const cartItem of cartItems) {
      const row = productRows.get(cartItem.productId);
      if (!row || row.product.vendorId !== input.vendorId || !row.product.isActive) {
        throw unprocessable("One or more cart items are no longer available");
      }
      if (
        !this.repos.catalog.isProductAvailable(row.product, row.inventory)
      ) {
        throw unprocessable(`${row.product.name} is out of stock`);
      }

      const unitPriceMinor = toMinorUnits(parseNumeric(row.product.price));
      const mrpMinor = toMinorUnits(parseNumeric(row.product.mrp));
      const lineTotalMinor = unitPriceMinor * cartItem.quantity;
      subtotalMinor += lineTotalMinor;

      orderLineItems.push({
        productId: row.product.id,
        productNameSnapshot: row.product.name,
        quantity: cartItem.quantity,
        unitPrice: fromMinorUnits(unitPriceMinor),
        mrp: fromMinorUnits(mrpMinor),
        discountAmount: fromMinorUnits(Math.max(0, mrpMinor - unitPriceMinor) * cartItem.quantity),
        taxAmount: "0.00",
        lineTotal: fromMinorUnits(lineTotalMinor),
        isVeg: row.product.isVeg ? 1 : 0,
        requiresPreparation: row.product.requiresPreparation,
      });
    }

    if (orderLineItems.length === 0) {
      throw badRequest("Cart is empty");
    }

    let deliveryFeeMinor = 0;
    if (input.fulfillmentType === "VENDOR_DELIVERY") {
      deliveryFeeMinor = toMinorUnits(parseNumeric(vendor.deliveryFee));
      if (input.fastDelivery && vendor.supportsFastDelivery) {
        deliveryFeeMinor += toMinorUnits(
          parseNumeric(vendor.fastDeliverySurcharge),
        );
      }
    } else if (input.fulfillmentType === "PARTNER_DELIVERY") {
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
        deliveryFeeMinor,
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

    const resolvedPaymentMode =
      paymentProfile?.paymentFlow === "DIRECT_UPI"
        ? "DIRECT_UPI"
        : paymentProfile?.paymentFlow === "COD"
          ? "COD"
          : input.paymentMode;

    const orderStatus = "PENDING_VENDOR_ACCEPTANCE" as const;
    const paymentStatus = "PENDING" as const;
    const expiresAt = new Date(Date.now() + ACCEPTANCE_WINDOW_MS);

    const order = await this.repos.order.createOrder(
      {
        orderNumber: generateOrderNumber(),
        userId,
        vendorId: input.vendorId,
        paymentMode: resolvedPaymentMode,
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
      },
      {
        afterInsert: async (tx, created) => {
          await this.deps?.integrationOrder?.persistOutboxForOrderTx?.(
            tx,
            created,
          );
        },
      },
    );

    if (resolvedPaymentMode !== "RAZORPAY") {
      await this.repos.cart.markCartConverted(cart.id);
    }

    if (couponId) {
      await this.repos.coupon.createRedemption({
        couponId,
        userId,
        orderId: order.id,
        discountAmount: fromMinorUnits(discountMinor),
      });
    }

    publishVendorOrderEvent("order.created", order);
    this.deps?.integrationOrder?.kickOutbox?.(5);

    this.fireAndForget(
      this.notifyUser({
        userId,
        type: "ORDER_UPDATE",
        title: "Order request sent",
        body: `Your order ${order.orderNumber} is awaiting shop confirmation.`,
        data: { orderId: order.id },
      }),
      "Customer FCM on createOrder failed",
      order.id,
    );

    if (vendor.ownerUserId && vendor.orderInboxNotificationsEnabled) {
      this.fireAndForget(
        this.notifyUser({
          userId: vendor.ownerUserId,
          type: "ORDER_UPDATE",
          title: "New Order Request",
          body: vendorNewOrderPushBody(order.fulfillmentType),
          data: {
            type: "new_order",
            orderId: order.id,
            vendorId: vendor.id,
          },
        }),
        "Vendor FCM on createOrder failed",
        order.id,
      );
    }

    if (this.deps?.whatsapp && vendor.whatsappNumber) {
      const itemSummary = orderLineItems
        .map((item) => `${item.quantity}x ${item.productNameSnapshot}`)
        .join(", ");
      this.fireAndForget(
        this.deps.whatsapp.sendOrderRequestToVendor({
          orderId: order.id,
          orderNumber: order.orderNumber,
          vendorId: vendor.id,
          vendorWhatsapp: vendor.whatsappNumber,
          totalMinor,
          itemSummary,
          fulfillmentLabel: vendorFulfillmentLabel(order.fulfillmentType),
        }),
        "WhatsApp on createOrder failed",
        order.id,
      );
    }

    const needsPreparation = orderNeedsPreparationFromLines(
      orderLineItems.map((item) => ({
        requiresPreparation: item.requiresPreparation,
      })),
      await needsPrepPromise,
    );
    const distance = deliveryAddressForDistance
      ? serializeShopCustomerDistance(vendor, deliveryAddressForDistance)
      : null;
    const actions = this.buildActions(order, paymentProfile);
    const response = {
      order: {
        ...serializeOrderSummary(order, vendor.name, { needsPreparation }),
        ...(distance ?? {}),
        bill: {
          subtotalMinor,
          taxAmountMinor: taxMinor,
          deliveryFeeMinor,
          platformFeeMinor,
          discountAmountMinor: discountMinor,
          totalAmountMinor: totalMinor,
        },
        actions,
      },
      actions,
    };

    if (storedIdempotencyKey) {
      try {
        await this.repos.order.saveIdempotency(
          storedIdempotencyKey,
          userId,
          "order",
          order.id,
          JSON.stringify(response),
        );
      } catch (error) {
        if (!isPgUniqueViolation(error)) throw error;
        const cached = await this.readCreateOrderIdempotency(
          userId,
          storedIdempotencyKey,
        );
        if (cached) return cached;
      }
    }

    return response;
  }

  private async readCreateOrderIdempotency(userId: string, storedKey: string) {
    const existing = await this.repos.order.getIdempotency(storedKey);
    if (!existing?.responseBody || existing.userId !== userId) {
      return null;
    }

    let cached: { order?: { id?: string } };
    try {
      cached = JSON.parse(existing.responseBody) as { order?: { id?: string } };
    } catch {
      await this.repos.order.deleteIdempotency(storedKey);
      return null;
    }

    const orderId = existing.resourceId ?? cached.order?.id;
    if (!orderId) {
      await this.repos.order.deleteIdempotency(storedKey);
      return null;
    }

    const stillThere = await this.repos.order.findByIdForUser(orderId, userId);
    if (!stillThere) {
      await this.repos.order.deleteIdempotency(storedKey);
      return null;
    }

    // Same cart → same idempotency key; once the prior order is terminal, allow a new one.
    if (
      isTerminalStatus(
        stillThere.orderStatus as Parameters<typeof isTerminalStatus>[0],
      )
    ) {
      await this.repos.order.deleteIdempotency(storedKey);
      return null;
    }

    return cached;
  }

  async cancelOrder(userId: string, orderId: string, reason?: string) {
    await this.expireOrderIfNeeded(orderId);
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");
    if (!canCustomerCancel(order.orderStatus)) {
      throw conflict("Order cannot be cancelled in its current state");
    }

    const updated = await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: "CANCELLED",
      changedByUserId: userId,
      reason,
      timestamps: { cancelledAt: new Date() },
    });

    await this.notifyUser({
      userId,
      type: "ORDER_UPDATE",
      title: "Order cancelled",
      body: `Order ${order.orderNumber} was cancelled.`,
      data: { orderId: order.id },
    });
    if (updated) {
      publishVendorOrderEvent("order.updated", updated);
      this.notifyIntegration(orderId);
    }

    return this.getOrder(userId, updated!.id);
  }

  async acceptOrder(
    vendorId: string,
    orderId: string,
    userId?: string,
    input?: { deliveryFeeMinor?: number },
  ) {
    if (userId) {
      await this.assertVendorOwnership(userId, vendorId);
    }
    await this.expireOrderIfNeeded(orderId);
    const order = await this.repos.order.findByIdForVendor(orderId, vendorId);
    if (!order) throw notFound("Order not found");
    if (order.orderStatus === "EXPIRED") {
      throw conflict("Order acceptance window has expired");
    }
    if (order.orderStatus === "CONFIRMED") {
      if (!userId) {
        return order;
      }
      return this.serializeVendorOrderMutation(order, userId);
    }
    if (!canVendorTransition(order.orderStatus, "CONFIRMED")) {
      throw conflict("Order cannot be accepted in its current state");
    }

    const billed =
      input?.deliveryFeeMinor === undefined
        ? order
        : await this.applyAcceptDeliveryFee(order, input.deliveryFeeMinor);

    const acceptedAt = new Date();
    const timestamps: {
      acceptedAt: Date;
      expiresAt?: Date;
    } = { acceptedAt };
    if (
      requiresPaymentBeforeFulfillment(billed.paymentMode) &&
      billed.paymentStatus === "PENDING"
    ) {
      timestamps.expiresAt = new Date(
        acceptedAt.getTime() + UNPAID_PAYMENT_DEADLINE_MS,
      );
    }

    const updated = await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: billed.orderStatus,
      toStatus: "CONFIRMED",
      changedByUserId: userId,
      timestamps,
    });

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Order accepted",
      body: `Your order ${order.orderNumber} was accepted by the shop.`,
      data: { orderId: order.id },
    });
    if (updated) {
      publishVendorOrderEvent("order.updated", updated);
      this.notifyIntegration(orderId);
    }

    if (this.deps?.whatsapp) {
      try {
        const customer = await this.repos.user.getById(order.userId);
        if (customer?.phone) {
          await this.deps.whatsapp.sendTextMessage({
            to: customer.phone,
            text: `✅ Order ${order.orderNumber} confirmed! The shop is preparing your items.`,
            orderId: order.id,
            eventType: "order_confirmed_customer",
          });
        }
      } catch {
        // WhatsApp must not break a successful order transition.
      }
    }

    if (!userId) {
      return updated;
    }
    if (!updated) {
      throw notFound("Order not found");
    }
    return this.serializeVendorOrderMutation(updated, userId);
  }

  private async applyAcceptDeliveryFee(
    order: NonNullable<Awaited<ReturnType<Repositories["order"]["findById"]>>>,
    deliveryFeeMinor: number,
  ) {
    if (order.paymentStatus !== "PENDING") {
      throw conflict("Delivery charge cannot be changed after payment has started");
    }
    if (order.fulfillmentType === "SELF_PICKUP") {
      if (deliveryFeeMinor !== 0) {
        throw unprocessable("Pickup orders cannot include a delivery charge");
      }
      return order;
    }

    let discountMinor = toMinorUnits(parseNumeric(order.discountAmount));
    if (order.couponId) {
      const coupon = await this.repos.coupon.findById(order.couponId);
      if (coupon?.discountType === "FREE_DELIVERY") {
        discountMinor = deliveryFeeMinor;
      }
    }

    const subtotalMinor = toMinorUnits(parseNumeric(order.subtotal));
    const platformFeeMinor = toMinorUnits(parseNumeric(order.platformFee));
    const taxMinor = toMinorUnits(parseNumeric(order.taxAmount));
    const totalMinor =
      subtotalMinor + deliveryFeeMinor + platformFeeMinor + taxMinor - discountMinor;
    if (totalMinor <= 0) {
      throw unprocessable("Order total must be positive");
    }

    const updated = await this.repos.order.updateOrderBill(order.id, {
      deliveryFee: fromMinorUnits(deliveryFeeMinor),
      discountAmount: fromMinorUnits(discountMinor),
      totalAmount: fromMinorUnits(totalMinor),
    });
    if (!updated) throw notFound("Order not found");
    return updated;
  }

  async rejectOrder(
    vendorId: string,
    orderId: string,
    reason?: string,
    userId?: string,
  ) {
    if (userId) {
      await this.assertVendorOwnership(userId, vendorId);
    }
    await this.expireOrderIfNeeded(orderId);
    const order = await this.repos.order.findByIdForVendor(orderId, vendorId);
    if (!order) throw notFound("Order not found");
    if (order.orderStatus === "REJECTED") {
      if (!userId) {
        return order;
      }
      return this.serializeVendorOrderMutation(order, userId);
    }
    if (!canVendorTransition(order.orderStatus, "REJECTED")) {
      throw conflict("Order cannot be rejected in its current state");
    }

    const updated = await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: "REJECTED",
      changedByUserId: userId,
      reason,
      timestamps: { rejectedAt: new Date() },
    });

    if (
      order.paymentStatus === "CAPTURED" ||
      order.paymentStatus === "VENDOR_PAYMENT_CONFIRMED" ||
      order.paymentStatus === "VENDOR_CONFIRMED" ||
      order.paymentStatus === "CUSTOMER_MARKED_PAID"
    ) {
      await this.initiateSupportedRefund(order.id, reason);
    }

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Order rejected",
      body: `Your order ${order.orderNumber} was rejected by the shop.`,
      data: { orderId: order.id },
    });
    if (updated) publishVendorOrderEvent("order.updated", updated);

    if (!userId) {
      return updated;
    }
    if (!updated) {
      throw notFound("Order not found");
    }
    return this.serializeVendorOrderMutation(updated, userId);
  }

  async updateOrderStatus(
    vendorId: string,
    orderId: string,
    toStatus:
      | "PACKING"
      | "OUT_FOR_DELIVERY"
      | "DELIVERED"
      | "COMPLETED",
    userId?: string,
  ) {
    if (userId) {
      await this.assertVendorOwnership(userId, vendorId);
    }
    const order = await this.repos.order.findByIdForVendor(orderId, vendorId);
    if (!order) throw notFound("Order not found");

    if (order.orderStatus === toStatus) {
      if (toStatus === "DELIVERED") {
        const completed = await this.repos.order.completeIfDelivered(
          orderId,
          userId,
        );
        if (!userId) return completed ?? order;
        if (!completed) throw notFound("Order not found");
        return this.serializeVendorOrderMutation(completed, userId);
      }
      if (!userId) return order;
      return this.serializeVendorOrderMutation(order, userId);
    }

    const isFirstFulfillmentStep =
      order.orderStatus === "CONFIRMED" &&
      (toStatus === "PACKING" || toStatus === "OUT_FOR_DELIVERY");
    if (
      isFirstFulfillmentStep &&
      !canStartFulfillment({
        orderStatus: order.orderStatus,
        paymentMode: order.paymentMode,
        paymentStatus: order.paymentStatus,
      })
    ) {
      throw conflict("Payment must be confirmed before fulfillment can begin");
    }

    const vendor = await this.repos.vendor.findById(vendorId);
    const needsPreparation = await this.needsPreparationForOrder(orderId, vendor);
    if (
      !canVendorTransition(order.orderStatus, toStatus, {
        fulfillmentType: order.fulfillmentType,
        needsPreparation,
      })
    ) {
      throw conflict("Invalid order status transition");
    }

    const timestamps: {
      deliveredAt?: Date;
      completedAt?: Date;
    } = {};
    if (toStatus === "DELIVERED") timestamps.deliveredAt = new Date();
    if (toStatus === "COMPLETED") timestamps.completedAt = new Date();

    const updated = await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus,
      changedByUserId: userId,
      timestamps,
    });

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Order update",
      body: `Your order ${order.orderNumber} is now ${toStatus.replaceAll("_", " ").toLowerCase()}.`,
      data: { orderId: order.id, status: toStatus },
    });
    if (updated) {
      publishVendorOrderEvent("order.updated", updated);
      this.notifyIntegration(orderId);
    }

    if (this.deps?.whatsapp) {
      try {
        const customer = await this.repos.user.getById(order.userId);
        if (customer?.phone) {
          if (toStatus === "OUT_FOR_DELIVERY") {
            await this.deps.whatsapp.sendTextMessage({
              to: customer.phone,
              text: `🛵 Order ${order.orderNumber} is on its way! Your delivery is heading to you now.`,
              orderId: order.id,
              eventType: "order_out_for_delivery_customer",
            });
          } else if (toStatus === "DELIVERED") {
            await this.deps.whatsapp.sendTextMessage({
              to: customer.phone,
              text: `📦 Order ${order.orderNumber} delivered! Enjoy. You can rate your experience in the Nazdikwala app.`,
              orderId: order.id,
              eventType: "order_delivered_customer",
            });
          }
        }
      } catch {
        // WhatsApp must not break a successful order transition.
      }
    }

    if (
      order.fulfillmentType === "PARTNER_DELIVERY" &&
      (toStatus === "PACKING" ||
        (toStatus === "OUT_FOR_DELIVERY" && order.orderStatus === "CONFIRMED"))
    ) {
      await new DeliveryService(this.repos, this.config, this.deps?.notify).tryAutoAssign(
        orderId,
        userId,
      );
    }

    const finalized =
      toStatus === "DELIVERED"
        ? ((await this.repos.order.completeIfDelivered(orderId, userId)) ??
          updated)
        : updated;

    if (!userId) {
      return finalized;
    }
    if (!finalized) {
      throw notFound("Order not found");
    }
    return this.serializeVendorOrderMutation(finalized, userId);
  }

  async confirmPayment(
    userId: string,
    orderId: string,
    role: "customer" | "vendor",
    vendorId?: string,
    screenshotAssetId?: string | null,
  ) {
    await this.escalateDirectUpiIfNeeded(orderId);

    let order =
      role === "customer"
        ? await this.repos.order.findByIdForUser(orderId, userId)
        : null;

    if (role === "vendor") {
      let resolvedVendorId = vendorId;
      if (!resolvedVendorId) {
        const owned = await this.repos.vendor.findByOwnerUserId(userId);
        resolvedVendorId = owned?.id;
      }
      if (!resolvedVendorId) {
        throw badRequest("vendorId is required for vendor confirmation");
      }
      await this.assertVendorOwnership(userId, resolvedVendorId);
      order = await this.repos.order.findByIdForVendor(orderId, resolvedVendorId);
    }

    if (!order) throw notFound("Order not found");
    if (order.paymentMode !== "DIRECT_UPI") {
      throw unprocessable("Payment confirmation is only for direct UPI orders");
    }
    if (order.orderStatus !== "CONFIRMED" && order.orderStatus !== "DISPUTED") {
      throw conflict("Payment is only available after the shop accepts the order");
    }

    if (role === "customer") {
      if (isCustomerMarkedPaid(order.paymentStatus) || isVendorPaymentConfirmed(order.paymentStatus)) {
        throw conflict("Payment has already been marked by the customer");
      }
      if (order.paymentStatus !== "PENDING") {
        throw conflict("Order is not awaiting customer payment confirmation");
      }

      if (screenshotAssetId) {
        const asset = await this.repos.media.findOwnedByUser(
          screenshotAssetId,
          userId,
        );
        if (!asset) throw badRequest("Invalid screenshotAssetId");
        if (asset.purpose !== "payment_screenshot") {
          throw badRequest("Asset is not a payment screenshot");
        }
        if (asset.status !== "UPLOADED") {
          throw badRequest("Screenshot upload is incomplete");
        }
      }

      const now = new Date();
      const disputeDeadline = new Date(
        now.getTime() + DIRECT_UPI_VENDOR_CONFIRM_WINDOW_MS,
      );

      await this.repos.order.updateOrderStatus({
        orderId: order.id,
        fromStatus: order.orderStatus,
        toStatus: order.orderStatus,
        changedByUserId: userId,
        paymentStatus: "CUSTOMER_MARKED_PAID",
        reason: "Customer marked payment as sent",
        timestamps: {
          customerMarkedPaidAt: now,
          disputeDeadlineAt: disputeDeadline,
        },
      });

      await this.repos.order.createPayment({
        orderId: order.id,
        provider: "DIRECT_UPI",
        paymentMode: "DIRECT_UPI",
        amount: order.totalAmount,
        status: "CUSTOMER_MARKED_PAID",
        screenshotAssetId: screenshotAssetId ?? undefined,
        metadata: JSON.stringify({
          claimedByUserId: userId,
          screenshotAssetId: screenshotAssetId ?? null,
        }),
      });

      const vendor = await this.repos.vendor.findById(order.vendorId);
      if (vendor?.ownerUserId && vendor.orderInboxNotificationsEnabled) {
        await this.notifyUser({
          userId: vendor.ownerUserId,
          type: "ORDER_UPDATE",
          title: "Customer marked payment",
          body: `Customer marked order ${order.orderNumber} as paid. Verify UPI credit before confirming.`,
          data: {
            orderId: order.id,
            event: "payment_claimed",
            screenshotAssetId: screenshotAssetId ?? null,
            amount: order.totalAmount,
          },
        });
      }
      publishVendorOrderEvent("order.updated", {
        ...order,
        paymentStatus: "CUSTOMER_MARKED_PAID",
      });

      return {
        status: "CUSTOMER_MARKED_PAID",
        paymentStatus: "CUSTOMER_MARKED_PAID",
        screenshotAssetId: screenshotAssetId ?? null,
        disputeDeadlineAt: disputeDeadline.toISOString(),
      };
    }

    // Vendor: Payment Received
    if (
      !isCustomerMarkedPaid(order.paymentStatus) &&
      order.orderStatus !== "DISPUTED"
    ) {
      throw conflict("Customer must mark payment before vendor confirmation");
    }

    const existing = await this.repos.order.findLatestDirectUpiPayment(order.id);

    await this.repos.order.updateOrderStatus({
      orderId: order.id,
      fromStatus: order.orderStatus,
      toStatus: "CONFIRMED",
      changedByUserId: userId,
      paymentStatus: "VENDOR_PAYMENT_CONFIRMED",
      reason: "Vendor confirmed payment received",
      timestamps: {
        disputeDeadlineAt: null,
      },
    });

    if (existing) {
      await this.repos.order.updatePaymentStatus(
        existing.id,
        "VENDOR_PAYMENT_CONFIRMED",
        existing.metadata ?? undefined,
        existing.screenshotAssetId,
      );
    } else {
      await this.repos.order.createPayment({
        orderId: order.id,
        provider: "DIRECT_UPI",
        paymentMode: "DIRECT_UPI",
        amount: order.totalAmount,
        status: "VENDOR_PAYMENT_CONFIRMED",
      });
    }

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Payment confirmed",
      body: `Payment for order ${order.orderNumber} was confirmed by the shop.`,
      data: { orderId: order.id, event: "payment_confirmed" },
    });
    publishVendorOrderEvent("order.updated", {
      ...order,
      orderStatus: "CONFIRMED",
      paymentStatus: "VENDOR_PAYMENT_CONFIRMED",
    });

    return {
      status: "VENDOR_PAYMENT_CONFIRMED",
      paymentStatus: "VENDOR_PAYMENT_CONFIRMED",
      screenshotAssetId: existing?.screenshotAssetId ?? null,
    };
  }

  async denyPayment(
    userId: string,
    orderId: string,
    vendorId: string,
    reason?: string,
  ) {
    await this.assertVendorOwnership(userId, vendorId);
    await this.escalateDirectUpiIfNeeded(orderId);
    const order = await this.repos.order.findByIdForVendor(orderId, vendorId);
    if (!order) throw notFound("Order not found");
    if (order.paymentMode !== "DIRECT_UPI") {
      throw unprocessable("Payment denial is only for direct UPI orders");
    }
    if (!isCustomerMarkedPaid(order.paymentStatus)) {
      throw conflict("No customer payment claim to dispute");
    }

    const now = new Date();
    const disputeDeadline = new Date(
      now.getTime() + DIRECT_UPI_DISPUTE_RESOLUTION_WINDOW_MS,
    );

    await this.repos.order.updateOrderStatus({
      orderId: order.id,
      fromStatus: order.orderStatus,
      toStatus: "DISPUTED",
      changedByUserId: userId,
      paymentStatus: "DISPUTED",
      reason: reason ?? "Vendor denied receiving payment",
      timestamps: { disputeDeadlineAt: disputeDeadline },
    });

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Payment disputed",
      body: `The shop disputed payment for order ${order.orderNumber}.`,
      data: { orderId: order.id, event: "payment_disputed" },
    });
    publishVendorOrderEvent("order.updated", {
      ...order,
      orderStatus: "DISPUTED",
      paymentStatus: "DISPUTED",
    });

    return {
      status: "DISPUTED",
      disputeDeadlineAt: disputeDeadline.toISOString(),
    };
  }

  async expirePendingForVendor(vendorId: string) {
    const pending = await this.repos.order.listForVendor(vendorId, "pending", 50);
    for (const order of pending) {
      await this.expireOrderIfNeeded(order.id);
    }
  }

  private async cancelUnpaidPaymentIfNeeded(orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) return;
    if (order.orderStatus !== "CONFIRMED" || order.paymentStatus !== "PENDING") {
      return;
    }
    if (!requiresPaymentBeforeFulfillment(order.paymentMode)) return;
    if (!order.expiresAt || order.expiresAt.getTime() > Date.now()) return;

    const updated = await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: "CANCELLED",
      reason: "Payment was not received within 30 minutes",
      timestamps: { cancelledAt: new Date(), expiresAt: null },
    });

    if (!updated) return;

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Order cancelled",
      body: `Order ${order.orderNumber} was cancelled because payment was not completed in time.`,
      data: { orderId: order.id, event: "payment_timeout_cancelled" },
    });
    publishVendorOrderEvent("order.updated", updated);
  }

  private async expireOrderIfNeeded(orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) return;
    if (order.orderStatus !== "PENDING_VENDOR_ACCEPTANCE") return;
    if (!order.expiresAt || order.expiresAt.getTime() > Date.now()) return;

    await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: "EXPIRED",
      reason: "Vendor did not respond within 5 minutes",
    });

    publishVendorOrderEvent("order.updated", {
      ...order,
      orderStatus: "EXPIRED",
    });

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Order expired",
      body: `Your order ${order.orderNumber} expired because the shop did not respond in time.`,
      data: { orderId: order.id },
    });
  }

  private async escalateDirectUpiIfNeeded(orderId: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order || order.paymentMode !== "DIRECT_UPI") return;
    if (!order.disputeDeadlineAt) return;
    if (order.disputeDeadlineAt.getTime() > Date.now()) return;

    if (
      isCustomerMarkedPaid(order.paymentStatus) &&
      order.orderStatus === "CONFIRMED"
    ) {
      const disputeDeadline = new Date(
        Date.now() + DIRECT_UPI_DISPUTE_RESOLUTION_WINDOW_MS,
      );
      await this.repos.order.updateOrderStatus({
        orderId: order.id,
        fromStatus: order.orderStatus,
        toStatus: "DISPUTED",
        paymentStatus: "DISPUTED",
        reason: "Vendor did not confirm payment within the resolution window",
        timestamps: { disputeDeadlineAt: disputeDeadline },
      });

      await this.notifyUser({
        userId: order.userId,
        type: "ORDER_UPDATE",
        title: "Payment disputed",
        body: `Payment for order ${order.orderNumber} is disputed because the shop did not confirm in time.`,
        data: { orderId: order.id, event: "payment_disputed" },
      });
      publishVendorOrderEvent("order.updated", {
        ...order,
        orderStatus: "DISPUTED",
        paymentStatus: "DISPUTED",
      });
      return;
    }

    if (order.orderStatus === "DISPUTED") {
      await this.repos.order.updateOrderStatus({
        orderId: order.id,
        fromStatus: order.orderStatus,
        toStatus: "CANCELLED",
        paymentStatus: "DISPUTED",
        reason: "Dispute was not resolved within 15 minutes",
        timestamps: {
          cancelledAt: new Date(),
          disputeDeadlineAt: null,
        },
      });

      await this.notifyUser({
        userId: order.userId,
        type: "ORDER_UPDATE",
        title: "Order cancelled",
        body: `Order ${order.orderNumber} was cancelled after an unresolved payment dispute.`,
        data: { orderId: order.id, event: "dispute_cancelled" },
      });
      publishVendorOrderEvent("order.updated", {
        ...order,
        orderStatus: "CANCELLED",
        paymentStatus: "DISPUTED",
      });
    }
  }

  private async expireStaleOrdersForUser(userId: string) {
    const active = await this.repos.order.listForUser(userId, "active", 50);
    for (const order of active) {
      if (
        order.orderStatus === "PENDING_VENDOR_ACCEPTANCE" &&
        order.expiresAt &&
        order.expiresAt.getTime() <= Date.now()
      ) {
        await this.expireOrderIfNeeded(order.id);
      }
      if (
        order.paymentMode === "DIRECT_UPI" &&
        order.disputeDeadlineAt &&
        order.disputeDeadlineAt.getTime() <= Date.now()
      ) {
        await this.escalateDirectUpiIfNeeded(order.id);
      }
      await this.cancelUnpaidPaymentIfNeeded(order.id);
      if (order.orderStatus === "DELIVERED") {
        await this.repos.order.completeIfDelivered(order.id);
      }
    }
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

    await this.repos.order.recomputeVendorRating(order.vendorId);

    return {
      id: review.id,
      rating: review.rating,
      comment: review.comment,
      createdAt: review.createdAt.toISOString(),
    };
  }

  /** A shop's ratings: the summary, then reviews newest first. */
  async listVendorReviews(
    vendorId: string,
    input: { limit?: number; before?: string },
  ) {
    const limit = Math.min(Math.max(input.limit ?? 20, 1), 50);
    const before = input.before ? new Date(input.before) : undefined;
    const [rows, breakdownRows] = await Promise.all([
      this.repos.order.listReviewsForVendor(
        vendorId,
        limit + 1,
        before && !Number.isNaN(before.getTime()) ? before : undefined,
      ),
      this.repos.order.reviewBreakdown(vendorId),
    ]);
    const page = rows.slice(0, limit);
    const breakdown: Record<string, number> = { "1": 0, "2": 0, "3": 0, "4": 0, "5": 0 };
    let total = 0;
    let sum = 0;
    for (const row of breakdownRows) {
      breakdown[String(row.rating)] = row.count;
      total += row.count;
      sum += row.rating * row.count;
    }
    return {
      summary: {
        average: total === 0 ? 0 : Math.round((sum / total) * 10) / 10,
        count: total,
        breakdown,
      },
      data: page.map((row) => ({
        id: row.id,
        rating: row.rating,
        comment: row.comment?.trim() || null,
        createdAt: row.createdAt.toISOString(),
        reviewerName: shortReviewerName(row.userName),
      })),
      nextCursor:
        rows.length > limit && page.length > 0
          ? page[page.length - 1]!.createdAt.toISOString()
          : null,
    };
  }

  private buildActions(
    order: {
      orderStatus: string;
      paymentMode: string;
      paymentStatus: string;
    },
    paymentProfile: { paymentFlow: string; upiId: string | null } | null,
  ) {
    const actions: string[] = ["view_order"];
    if (order.orderStatus === "PENDING_VENDOR_ACCEPTANCE") {
      actions.push("await_vendor_acceptance");
      actions.push("cancel_order");
    }
    if (
      canCustomerCancel(
        order.orderStatus as Parameters<typeof canCustomerCancel>[0],
      )
    ) {
      actions.push("cancel_order");
    }
    if (
      order.paymentMode === "DIRECT_UPI" &&
      order.orderStatus === "CONFIRMED" &&
      order.paymentStatus === "PENDING"
    ) {
      actions.push("view_upi_instructions");
      actions.push("open_upi_app");
      actions.push("mark_payment_sent");
      actions.push("attach_payment_screenshot");
    }
    if (
      order.paymentMode === "DIRECT_UPI" &&
      order.orderStatus === "CONFIRMED" &&
      isCustomerMarkedPaid(order.paymentStatus)
    ) {
      actions.push("await_vendor_payment_confirmation");
    }
    if (
      order.paymentMode === "DIRECT_UPI" &&
      (order.orderStatus === "CONFIRMED" || order.orderStatus === "DISPUTED") &&
      (isCustomerMarkedPaid(order.paymentStatus) ||
        order.paymentStatus === "DISPUTED")
    ) {
      actions.push("vendor_confirm_payment");
      actions.push("view_payment_screenshot");
    }
    if (
      order.paymentMode === "RAZORPAY" &&
      order.paymentStatus === "PENDING" &&
      order.orderStatus !== "DISPUTED" &&
      !isTerminalStatus(order.orderStatus as Parameters<typeof isTerminalStatus>[0])
    ) {
      actions.push("pay_now");
    }
    if (
      paymentProfile?.paymentFlow === "DIRECT_UPI" &&
      order.orderStatus === "CONFIRMED" &&
      isVendorPaymentConfirmed(order.paymentStatus)
    ) {
      actions.push("track_order");
    }
    if (isTerminalStatus(order.orderStatus as Parameters<typeof isTerminalStatus>[0])) {
      actions.push("view_history");
    }
    return [...new Set(actions)];
  }

  private async validateCouponInternal(
    userId: string,
    code: string,
    vendorId: string,
    subtotalMinor: number,
    paymentMode: string,
    deliveryFeeMinor = 0,
  ) {
    const coupon = await this.repos.coupon.findByCode(code);
    if (!coupon || !(await this.repos.coupon.isCouponValid(coupon))) {
      throw badRequest("Invalid or expired coupon");
    }

    if (coupon.vendorId && coupon.vendorId !== vendorId) {
      throw badRequest("Coupon is not valid for this shop");
    }

    if (coupon.usageLimit) {
      const totalRedemptions = await this.repos.coupon.countTotalRedemptions(
        coupon.id,
      );
      if (totalRedemptions >= coupon.usageLimit) {
        throw unprocessable("Coupon usage limit reached");
      }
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
    } else if (coupon.discountType === "FREE_DELIVERY") {
      discountMinor = deliveryFeeMinor;
    }

    if (coupon.discountType !== "FREE_DELIVERY") {
      discountMinor = Math.min(discountMinor, subtotalMinor);
    }

    return {
      couponId: coupon.id,
      discountMinor,
      label: coupon.label ?? coupon.code,
    };
  }

  async createDispute(userId: string, orderId: string, reason: string) {
    const order = await this.findOrderForParticipant(userId, orderId);
    const existing = await this.repos.payment.findOpenDispute(orderId);
    if (existing) {
      return {
        id: existing.id,
        status: existing.status,
        reason: existing.reason,
        createdAt: existing.createdAt.toISOString(),
      };
    }

    const dispute = await this.repos.payment.createDispute({
      orderId,
      openedByUserId: userId,
      reason: reason.trim(),
    });

    if (
      order.paymentMode === "DIRECT_UPI" &&
      (isCustomerMarkedPaid(order.paymentStatus) ||
        order.paymentStatus === "PENDING")
    ) {
      await this.repos.order.updateOrderStatus({
        orderId,
        fromStatus: order.orderStatus,
        toStatus: order.orderStatus === "DISPUTED" ? order.orderStatus : "DISPUTED",
        paymentStatus: "DISPUTED",
        timestamps: {
          disputeDeadlineAt: new Date(
            Date.now() + DIRECT_UPI_DISPUTE_RESOLUTION_WINDOW_MS,
          ),
        },
      });
    }

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Payment dispute opened",
      body: `A dispute was opened for order ${order.orderNumber}.`,
      data: { orderId, event: "dispute_opened" },
    });
    publishVendorOrderEvent("order.updated", {
      ...order,
      orderStatus: order.orderStatus === "DISPUTED" ? order.orderStatus : "DISPUTED",
      paymentStatus: "DISPUTED",
    });

    return {
      id: dispute.id,
      status: dispute.status,
      reason: dispute.reason,
      createdAt: dispute.createdAt.toISOString(),
    };
  }

  async listRefunds(userId: string, orderId: string) {
    await this.findOrderForParticipant(userId, orderId);
    const refunds = await this.repos.payment.listRefundsForOrder(orderId);
    return {
      data: refunds.map((refund) => ({
        id: refund.id,
        amount: refund.amount,
        status: refund.status,
        provider: refund.provider,
        reason: refund.reason,
        createdAt: refund.createdAt.toISOString(),
        updatedAt: refund.updatedAt.toISOString(),
      })),
    };
  }

  async confirmVendorHandledRefund(
    userId: string,
    orderId: string,
    notes?: string,
  ) {
    const order = await this.findOrderForParticipant(userId, orderId);
    const ownsVendor = await this.userOwnsVendor(userId, order.vendorId);
    if (!ownsVendor) {
      throw forbidden("Only the shop can mark a direct refund as processed");
    }

    const refunds = await this.repos.payment.listRefundsForOrder(orderId);
    const pending = refunds.find(
      (refund) =>
        refund.status === "PENDING" && refund.provider === "DIRECT_UPI",
    );
    if (!pending) {
      const processed = refunds.find((refund) => refund.status === "PROCESSED");
      if (processed) {
        return {
          id: processed.id,
          status: processed.status,
        };
      }
      throw notFound("No pending vendor refund found");
    }

    const updated = await this.repos.payment.updateRefundStatus(
      pending.id,
      "PROCESSED",
      pending.providerRefundId ?? undefined,
      JSON.stringify({ notes: notes ?? null }),
    );
    await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: order.orderStatus,
      paymentStatus: "REFUNDED",
    });
    return { id: updated!.id, status: updated!.status };
  }

  async refundCapturedOrder(orderId: string, reason?: string) {
    if (!this.deps?.payment) {
      throw unprocessable("Payment service is not configured");
    }
    return this.deps.payment.refundCapturedOrder(orderId, reason);
  }

  private async initiateSupportedRefund(orderId: string, reason?: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) return null;

    const existing = await this.repos.payment.listRefundsForOrder(orderId);
    if (existing.some((refund) => refund.status !== "FAILED")) {
      return existing[0];
    }

    if (order.paymentMode === "RAZORPAY" && this.deps?.payment) {
      return this.deps.payment.refundCapturedOrder(orderId, reason);
    }

    if (order.paymentMode !== "DIRECT_UPI") {
      return null;
    }

    const payments = await this.repos.order.listPayments(orderId);
    const payment = payments.find((row) => row.paymentMode === "DIRECT_UPI");
    if (!payment) {
      return null;
    }

    const refund = await this.repos.payment.createRefund({
      orderId,
      paymentId: payment.id,
      provider: "DIRECT_UPI",
      amount: order.totalAmount,
      status: "PENDING",
      reason: reason ?? "order_rejected",
      metadata: JSON.stringify({ handledBy: "vendor" }),
    });

    await this.notifyUser({
      userId: order.userId,
      type: "ORDER_UPDATE",
      title: "Refund pending",
      body: `The shop will refund order ${order.orderNumber} directly. Track refund status in the order details.`,
      data: { orderId, event: "refund_pending" },
    });

    return refund;
  }

  private async findOrderForParticipant(userId: string, orderId: string) {
    const asCustomer = await this.repos.order.findByIdForUser(orderId, userId);
    if (asCustomer) return asCustomer;
    const order = await this.repos.order.findById(orderId);
    if (order && (await this.userOwnsVendor(userId, order.vendorId))) {
      return order;
    }
    throw notFound("Order not found");
  }
}

export class CouponService {
  constructor(private readonly repos: Repositories) {}

  async validate(input: {
    userId: string;
    code: string;
    vendorId: string;
    subtotalMinor: number;
    deliveryFeeMinor?: number;
    paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
  }) {
    const coupon = await this.repos.coupon.findByCode(input.code);
    if (!coupon || !(await this.repos.coupon.isCouponValid(coupon))) {
      throw badRequest("Invalid or expired coupon");
    }

    if (coupon.vendorId && coupon.vendorId !== input.vendorId) {
      throw badRequest("Coupon is not valid for this shop");
    }

    if (coupon.usageLimit) {
      const totalRedemptions = await this.repos.coupon.countTotalRedemptions(
        coupon.id,
      );
      if (totalRedemptions >= coupon.usageLimit) {
        throw unprocessable("Coupon usage limit reached");
      }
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

    if (coupon.perUserLimit) {
      const count = await this.repos.coupon.countUserRedemptions(
        coupon.id,
        input.userId,
      );
      if (count >= coupon.perUserLimit) {
        throw unprocessable("Coupon usage limit reached");
      }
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
      discountMinor = input.deliveryFeeMinor ?? 0;
    }

    if (coupon.discountType !== "FREE_DELIVERY") {
      discountMinor = Math.min(discountMinor, input.subtotalMinor);
    }

    return {
      valid: true,
      couponId: coupon.id,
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
    private readonly finance?: {
      wallet?: import("./wallet.service.js").WalletService;
      subscription?: import("./subscription.service.js").SubscriptionService;
    },
  ) {}

  runVendorSettlements() {
    return this.repos.payment.runVendorSettlements();
  }

  listSettlements(filters?: {
    beneficiaryId?: string;
    status?: string;
    limit?: number;
  }) {
    return this.repos.payment.listSettlements(filters);
  }

  async createRazorpayOrder(userId: string, orderId: string) {
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");

    if (order.paymentMode !== "RAZORPAY") {
      throw unprocessable("Order does not use Razorpay");
    }

    const amountMinor = toMinorUnits(parseNumeric(order.totalAmount));
    const existing = await this.repos.payment.findLatestRazorpayPayment(order.id);
    if (existing?.status === "CAPTURED") {
      throw unprocessable("Payment already captured");
    }
    if (existing?.status === "PENDING" && existing.providerOrderId) {
      return {
        orderId: order.id,
        razorpayOrderId: existing.providerOrderId,
        amountMinor,
        currency: "INR",
        keyId: this.config.razorpay.keyId || "rzp_test_placeholder",
      };
    }

    let providerOrderId: string;
    if (isRazorpayConfigured(this.config.razorpay)) {
      providerOrderId = await createRazorpayProviderOrder(this.config.razorpay, {
        amountMinor,
        receipt: order.orderNumber,
        notes: {
          orderId: order.id,
          userId,
        },
      });
    } else if (this.config.apiEnv !== "production") {
      providerOrderId = `rzp_order_${order.id.replace(/-/g, "").slice(0, 20)}`;
    } else {
      throw unprocessable("Razorpay is not configured");
    }

    if (existing) {
      await this.repos.payment.updateProviderOrderId(existing.id, providerOrderId);
    } else {
      await this.repos.order.createPayment({
        orderId: order.id,
        provider: "RAZORPAY",
        paymentMode: "RAZORPAY",
        amount: order.totalAmount,
        providerOrderId,
        status: "PENDING",
      });
    }

    return {
      orderId: order.id,
      razorpayOrderId: providerOrderId,
      amountMinor,
      currency: "INR",
      keyId: this.config.razorpay.keyId || "rzp_test_placeholder",
    };
  }

  async verifyRazorpayPayment(
    userId: string,
    input: {
      orderId: string;
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature?: string;
    },
  ) {
    const order = await this.repos.order.findByIdForUser(input.orderId, userId);
    if (!order) throw notFound("Order not found");
    if (order.paymentMode !== "RAZORPAY") {
      throw unprocessable("Order does not use Razorpay");
    }

    const captured = {
      orderId: order.id,
      paymentStatus: "CAPTURED" as const,
      verified: true as const,
    };

    if (order.paymentStatus === "CAPTURED") {
      return captured;
    }

    const mustConfirm =
      this.config.apiEnv === "production" ||
      isRazorpayConfigured(this.config.razorpay);

    // The signature only proves that this Razorpay order was paid, so that
    // order must be the one created for this order. Otherwise one payment
    // could be replayed on any other order.
    let payment = await this.repos.payment.findPaymentByProviderOrderId(
      input.razorpayOrderId,
    );
    if (!mustConfirm && (!payment || payment.orderId !== order.id)) {
      payment = await this.repos.payment.findLatestRazorpayPayment(order.id);
    }
    if (!payment || payment.orderId !== order.id) {
      throw notFound("Payment record not found");
    }

    if (payment.status === "CAPTURED") {
      return captured;
    }

    const signature = input.razorpaySignature?.trim() ?? "";
    const hmacOk = verifyRazorpayPaymentSignature(this.config.razorpay, {
      razorpayOrderId: input.razorpayOrderId,
      razorpayPaymentId: input.razorpayPaymentId,
      razorpaySignature: signature,
    });
    let confirmed = hmacOk;

    if (!confirmed && mustConfirm && !signature) {
      const remote = await fetchRazorpayPayment(
        this.config.razorpay,
        input.razorpayPaymentId,
      );
      const providerOrderId =
        payment.providerOrderId ?? input.razorpayOrderId;
      confirmed = Boolean(
        remote && razorpayRemotePaymentConfirmsOrder(remote, providerOrderId),
      );
    }

    if (!confirmed && mustConfirm) {
      throw badRequest("Invalid Razorpay payment signature");
    }

    await this.repos.payment.captureWithOrderLedger({
      paymentId: payment.id,
      providerPaymentId: input.razorpayPaymentId,
      status: "CAPTURED",
      metadata: JSON.stringify(input),
      order: { ...order, platformFee: order.platformFee ?? "0" },
    });

    await this.repos.order.updateOrderStatus({
      orderId: order.id,
      fromStatus: order.orderStatus,
      toStatus: order.orderStatus,
      paymentStatus: "CAPTURED",
    });
    await this.repos.cart.markActiveCartConverted(order.userId, order.vendorId);

    return captured;
  }

  async processRazorpayWebhook(rawBody: string, signature: string | undefined) {
    if (
      this.config.razorpay.webhookSecret &&
      !verifyRazorpayWebhookSignature(this.config.razorpay, rawBody, signature)
    ) {
      throw badRequest("Invalid Razorpay webhook signature");
    }

    const payload = JSON.parse(rawBody) as {
      event?: string;
      payload?: {
        payment?: {
          entity?: {
            id?: string;
            order_id?: string;
            status?: string;
            amount?: number;
            notes?: Record<string, string>;
          };
        };
        subscription?: {
          entity?: {
            id?: string;
            status?: string;
            notes?: Record<string, string>;
          };
        };
        invoice?: {
          entity?: {
            subscription_id?: string;
          };
        };
        refund?: {
          entity?: {
            id?: string;
            payment_id?: string;
            status?: string;
          };
        };
      };
    };

    const eventType = payload.event ?? "unknown";
    const paymentEntity = payload.payload?.payment?.entity;
    const subscriptionEntity = payload.payload?.subscription?.entity;
    const invoiceEntity = payload.payload?.invoice?.entity;
    const refundEntity = payload.payload?.refund?.entity;
    const fallbackId =
      paymentEntity?.id ?? subscriptionEntity?.id ?? String(rawBody.length);
    let externalId = `${eventType}:${fallbackId}`;
    if (
      (eventType === "payment.captured" || eventType === "payment.failed") &&
      paymentEntity?.id
    ) {
      externalId = `payment:${paymentEntity.id}`;
    } else if (
      (eventType === "refund.created" || eventType === "refund.processed") &&
      refundEntity?.id
    ) {
      externalId = `refund:${refundEntity.id}`;
    } else if (eventType.startsWith("subscription.") && subscriptionEntity?.id) {
      externalId = `subscription:${eventType}:${subscriptionEntity.id}`;
    }

    const existing = await this.repos.payment.findPaymentEventByExternalId(
      externalId,
    );
    if (existing) {
      return { received: true, duplicate: true };
    }

    let orderId: string | undefined;
    let paymentId: string | undefined;

    if (paymentEntity?.order_id && eventType === "payment.captured") {
      await this.finance?.wallet?.creditProviderOrder(paymentEntity.order_id);

      const payment = await this.repos.payment.findPaymentByProviderOrderId(
        paymentEntity.order_id,
      );
      if (payment) {
        paymentId = payment.id;
        orderId = payment.orderId;
        const order = await this.repos.order.findById(payment.orderId);
        if (order) {
          await this.repos.payment.captureWithOrderLedger({
            paymentId: payment.id,
            providerPaymentId: paymentEntity.id ?? payment.providerPaymentId ?? "",
            status: "CAPTURED",
            metadata: rawBody,
            order: { ...order, platformFee: order.platformFee ?? "0" },
          });
          await this.repos.order.updateOrderStatus({
            orderId: order.id,
            fromStatus: order.orderStatus,
            toStatus: order.orderStatus,
            paymentStatus: "CAPTURED",
          });
          await this.repos.cart.markActiveCartConverted(
            order.userId,
            order.vendorId,
          );
        } else {
          await this.repos.payment.updatePaymentCapture({
            paymentId: payment.id,
            providerPaymentId: paymentEntity.id ?? payment.providerPaymentId ?? "",
            status: "CAPTURED",
            metadata: rawBody,
          });
        }
      }
    }

    const providerSubscriptionId =
      subscriptionEntity?.id ?? invoiceEntity?.subscription_id;
    if (providerSubscriptionId) {
      await this.finance?.subscription?.applyProviderEvent({
        providerSubscriptionId,
        eventType,
        userId: subscriptionEntity?.notes?.userId,
      });
    }

    await this.repos.payment.createPaymentEvent({
      externalId,
      provider: "RAZORPAY",
      eventType,
      orderId,
      paymentId,
      payload: rawBody,
    });

    return { received: true, processed: true };
  }

  async refundCapturedOrder(orderId: string, reason?: string) {
    const order = await this.repos.order.findById(orderId);
    if (!order) throw notFound("Order not found");
    if (order.paymentStatus !== "CAPTURED" && order.paymentStatus !== "REFUNDED") {
      return null;
    }

    const existingRefunds = await this.repos.payment.listRefundsForOrder(orderId);
    if (existingRefunds.some((refund) => refund.status === "PROCESSED")) {
      return existingRefunds[0];
    }

    const payment = await this.repos.payment.findLatestRazorpayPayment(orderId);
    if (!payment?.providerPaymentId) {
      throw unprocessable("No captured Razorpay payment found for refund");
    }

    const amountMinor = toMinorUnits(parseNumeric(order.totalAmount));
    let providerRefundId: string | undefined;
    let status = "PROCESSED";

    if (isRazorpayConfigured(this.config.razorpay)) {
      const refund = await createRazorpayRefund(this.config.razorpay, {
        paymentId: payment.providerPaymentId,
        amountMinor,
        notes: { orderId, reason: reason ?? "order_rejected" },
      });
      providerRefundId = refund.id;
      status = refund.status === "failed" ? "FAILED" : "PROCESSED";
    } else if (this.config.apiEnv !== "production") {
      providerRefundId = `rfnd_dev_${orderId.slice(0, 8)}`;
    } else {
      throw unprocessable("Razorpay is not configured for refunds");
    }

    const refundRecord = await this.repos.payment.createRefundWithLedger({
      orderId,
      paymentId: payment.id,
      provider: "RAZORPAY",
      providerRefundId,
      amount: order.totalAmount,
      status,
      reason,
      metadata: JSON.stringify({ providerRefundId }),
      order: { ...order, platformFee: order.platformFee ?? "0" },
    });

    await this.repos.order.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: order.orderStatus,
      paymentStatus: "REFUNDED",
    });

    return refundRecord;
  }

  async getDirectUpiInstructions(userId: string, orderId: string) {
    const order = await this.repos.order.findByIdForUser(orderId, userId);
    if (!order) throw notFound("Order not found");

    if (order.paymentMode !== "DIRECT_UPI") {
      throw unprocessable("Order does not use direct UPI");
    }

    if (order.orderStatus !== "CONFIRMED") {
      throw unprocessable("UPI instructions are available only after shop acceptance");
    }

    if (
      isCustomerMarkedPaid(order.paymentStatus) ||
      isVendorPaymentConfirmed(order.paymentStatus)
    ) {
      throw unprocessable("Payment has already been marked for this order");
    }

    const vendor = await this.repos.vendor.findById(order.vendorId);
    const profile = await this.repos.vendor.getPaymentProfile(order.vendorId);
    if (!profile?.upiId) {
      throw unprocessable("Vendor UPI is not configured");
    }

    const amountMajor = parseNumeric(order.totalAmount).toFixed(2);
    const deepLink = buildUpiPayDeepLink({
      vendorUpiId: profile.upiId,
      vendorName: vendor?.name ?? "Vendor",
      amountMajor,
      orderNumber: order.orderNumber,
    });

    return {
      orderId: order.id,
      orderNumber: order.orderNumber,
      vendorName: vendor?.name ?? null,
      upiId: profile.upiId,
      upiQrUrl: toPublicMediaUrl(profile.upiQrUrl),
      amountMinor: toMinorUnits(parseNumeric(order.totalAmount)),
      amount: amountMajor,
      currency: "INR",
      deepLink,
      note: `Order-${order.orderNumber}`,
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

  async markAllRead(userId: string) {
    const rows = await this.repos.notification.markAllUnreadForUser(userId);
    const readAt = new Date().toISOString();
    return {
      updatedCount: rows.length,
      readAt,
    };
  }

  async clearInbox(userId: string) {
    const rows = await this.repos.notification.deleteAllForUser(userId);
    return { deletedCount: rows.length };
  }
}

/** "Priya Sharma" shows as "Priya S."; reviewers stay lightly anonymous. */
function shortReviewerName(name: string | null): string {
  const parts = (name ?? "").trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return "Customer";
  if (parts.length === 1) return parts[0]!;
  return `${parts[0]} ${parts[parts.length - 1]![0]!.toUpperCase()}.`;
}
