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
