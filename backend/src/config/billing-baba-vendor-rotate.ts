export function resolveBillingBabaVendorRotateEnabled(apiEnv: string): boolean {
  const raw = process.env.BILLING_BABA_VENDOR_ROTATE_ENABLED?.trim().toLowerCase();
  if (raw === "1" || raw === "true" || raw === "yes") {
    return true;
  }
  if (raw === "0" || raw === "false" || raw === "no") {
    return false;
  }
  return apiEnv !== "production";
}