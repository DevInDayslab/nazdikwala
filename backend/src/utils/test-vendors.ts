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

/** POSIX regex for SQL `!~` so bbox caps don't fill with integration seed shops. */
export const TEST_VENDOR_NAME_SQL_REGEX =
  "^(Integration Shop |Ads Shop |Ads E2E Shop |Coupon Shop |Messaging Shop )[0-9]+$|^Catalog Test Shop$";
