export type VendorOpsEvent = {
  type: "order.created" | "order.updated";
  vendorId: string;
  orderId: string;
  orderStatus: string;
  paymentStatus: string;
};

type Listener = (event: VendorOpsEvent) => void;

/**
 * In-process pub/sub for vendor operational events (orders).
 * Same ceiling as the chat hub: one Fastify process, no Redis.
 */
class VendorOpsHub {
  private readonly vendorListeners = new Map<string, Set<Listener>>();
  private readonly globalListeners = new Set<Listener>();

  publish(event: VendorOpsEvent) {
    const listeners = [
      ...this.globalListeners,
      ...(this.vendorListeners.get(event.vendorId) ?? []),
    ];
    for (const listener of listeners) {
      try {
        listener(event);
      } catch {
        // Ignore subscriber errors so one bad client does not break fan-out.
      }
    }
  }

  /** Server-side consumers that care about every vendor's orders. */
  subscribeAll(listener: Listener) {
    this.globalListeners.add(listener);
    return () => {
      this.globalListeners.delete(listener);
    };
  }

  subscribeVendor(vendorId: string, listener: Listener) {
    const set = this.vendorListeners.get(vendorId) ?? new Set<Listener>();
    set.add(listener);
    this.vendorListeners.set(vendorId, set);
    return () => {
      const current = this.vendorListeners.get(vendorId);
      if (!current) return;
      current.delete(listener);
      if (current.size === 0) {
        this.vendorListeners.delete(vendorId);
      }
    };
  }
}

export const vendorOpsHub = new VendorOpsHub();

export function publishVendorOrderEvent(
  type: VendorOpsEvent["type"],
  order: {
    id: string;
    vendorId: string;
    orderStatus: string;
    paymentStatus: string;
  },
) {
  vendorOpsHub.publish({
    type,
    vendorId: order.vendorId,
    orderId: order.id,
    orderStatus: order.orderStatus,
    paymentStatus: order.paymentStatus,
  });
}
