const TEST_VENDOR_NAME_PATTERNS = [
  /^Integration Shop \d+$/,
  /^Ads Shop \d+$/,
  /^Ads E2E Shop \d+$/,
  /^Coupon Shop \d+$/,
  /^Messaging Shop \d+$/,
  /^Catalog Test Shop$/,
] as const;

export function isTestVendorName(name: string) {
  const trimmed = name.trim();
  return TEST_VENDOR_NAME_PATTERNS.some((pattern) => pattern.test(trimmed));
}
