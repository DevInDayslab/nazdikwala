/** NW vendor fulfillment — enqueue BB stock movement (no invoice yet). */
export function shouldEnqueueBillingBabaStockOnFulfillment(
  orderStatus: string,
  hasInvoice: boolean,
): boolean {
  if (hasInvoice) {
    return false;
  }
  return orderStatus === "DELIVERED" || orderStatus === "COMPLETED";
}

const STOCK_BACKFILL_WINDOW_MS = 24 * 60 * 60 * 1000;

/**
 * Re-syncing an old order must not deduct its stock long after the fact: the
 * shop has usually corrected Billing Baba stock by hand by then.
 */
export function isWithinStockBackfillWindow(
  fulfilledAt: Date | null,
  now = new Date(),
): boolean {
  if (!fulfilledAt) {
    return true;
  }
  return now.getTime() - fulfilledAt.getTime() <= STOCK_BACKFILL_WINDOW_MS;
}

export function mapNwOrderStatusToBb(
  orderStatus: string,
  hasInvoice: boolean,
): "pending" | "accepted" | "rejected" | "completed" | null {
  if (hasInvoice) {
    return "completed";
  }
  if (orderStatus === "PENDING_VENDOR_ACCEPTANCE") {
    return "pending";
  }
  if (
    orderStatus === "CANCELLED" ||
    orderStatus === "REJECTED" ||
    orderStatus === "EXPIRED"
  ) {
    return "rejected";
  }
  if (
    orderStatus === "CONFIRMED" ||
    orderStatus === "PACKING" ||
    orderStatus === "OUT_FOR_DELIVERY" ||
    orderStatus === "DELIVERED" ||
    orderStatus === "COMPLETED" ||
    orderStatus === "DISPUTED"
  ) {
    return "accepted";
  }
  return null;
}
