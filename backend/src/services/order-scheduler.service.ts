import { UNPAID_PAYMENT_REMINDER_MS } from "../domain/order-state-machine.js";
import type { Repositories } from "../repositories/index.js";
import { publishVendorOrderEvent } from "../realtime/vendor-ops-hub.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";

export class OrderSchedulerService {
  private timer: ReturnType<typeof setInterval> | null = null;

  constructor(
    private readonly repos: Repositories,
    private readonly notify: NotificationDispatchService,
  ) {}

  start(intervalMs = 30_000) {
    if (this.timer) {
      return;
    }
    void this.tick();
    this.timer = setInterval(() => {
      void this.tick();
    }, intervalMs);
  }

  stop() {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  async tick() {
    await this.expirePendingOrders();
    await this.remindUnpaidPayments();
    await this.cancelUnpaidPayments();
    await this.resolveExpiredDisputes();
  }

  private async expirePendingOrders() {
    const expired = await this.repos.order.expirePendingOrders();
    for (const order of expired) {
      publishVendorOrderEvent("order.updated", order);
      await this.notify.notify({
        userId: order.userId,
        type: "ORDER_UPDATE",
        title: "Order expired",
        body: `Your order ${order.orderNumber} expired because the shop did not respond in time.`,
        data: { orderId: order.id, event: "order_expired" },
      });
    }
  }

  private async remindUnpaidPayments() {
    const due = await this.repos.order.listUnpaidOrdersNeedingPaymentReminder(
      new Date(),
      UNPAID_PAYMENT_REMINDER_MS,
    );
    for (const order of due) {
      const alreadySent = await this.repos.notification.hasOrderNotificationEvent(
        order.id,
        "payment_reminder",
      );
      if (alreadySent) continue;

      await this.notify.notify({
        userId: order.userId,
        type: "ORDER_UPDATE",
        title: "Complete your payment",
        body: `Your order ${order.orderNumber} is waiting for payment. Pay soon to avoid cancellation.`,
        data: {
          orderId: order.id,
          event: "payment_reminder",
          paymentDeadlineAt: order.expiresAt?.toISOString(),
        },
      });
    }
  }

  private async cancelUnpaidPayments() {
    const cancelled = await this.repos.order.cancelUnpaidPaymentExpired();
    for (const order of cancelled) {
      publishVendorOrderEvent("order.updated", order);
      await this.notify.notify({
        userId: order.userId,
        type: "ORDER_UPDATE",
        title: "Order cancelled",
        body: `Order ${order.orderNumber} was cancelled because payment was not completed in time.`,
        data: { orderId: order.id, event: "payment_timeout_cancelled" },
      });
    }
  }

  private async resolveExpiredDisputes() {
    const disputed = await this.repos.order.listExpiredDisputes();
    for (const order of disputed) {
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
      await this.repos.payment.resolveOpenDisputes(
        order.id,
        "Order cancelled: not resolved in time",
      );

      await this.notify.notify({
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
}
