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
    orderStatus === "COMPLETED"
  ) {
    return "accepted";
  }
  return null;
}
