/** Matches vendor app `vendorOrderListBucket` and backend `VENDOR_*_STATUSES`. */
export type VendorOrderListTab = "pending" | "active" | "completed" | "all";

export function vendorOrderListBucket(
  orderStatus: string,
): Exclude<VendorOrderListTab, "all"> {
  switch (orderStatus) {
    case "PENDING_VENDOR_ACCEPTANCE":
      return "pending";
    case "CONFIRMED":
    case "PACKING":
    case "OUT_FOR_DELIVERY":
    case "DISPUTED":
      return "active";
    default:
      return "completed";
  }
}

export function orderMatchesVendorListTab(
  orderStatus: string,
  tab: VendorOrderListTab,
): boolean {
  if (tab === "all") return true;
  return vendorOrderListBucket(orderStatus) === tab;
}
