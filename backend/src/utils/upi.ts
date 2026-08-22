import { randomUUID } from "node:crypto";

/** Build a standard UPI intent deep link for direct P2P checkout. */
export function buildUpiPayDeepLink(input: {
  vendorUpiId: string;
  vendorName: string;
  amountMajor: string;
  orderNumber: string;
}): string {
  const params = new URLSearchParams({
    pa: input.vendorUpiId,
    pn: input.vendorName,
    am: input.amountMajor,
    tn: `Order-${input.orderNumber}`,
    cu: "INR",
  });
  return `upi://pay?${params.toString()}`;
}

export function newMediaAssetId() {
  return randomUUID();
}
