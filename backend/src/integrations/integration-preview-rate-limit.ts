import type { IntegrationConfig } from "../config/integration.config.js";
import { IntegrationErrors } from "./integration-app-error.js";

type Bucket = { count: number; windowStart: number };

const vendorBuckets = new Map<string, Bucket>();
const ipBuckets = new Map<string, Bucket>();

const WINDOW_MS = 60_000;

function checkBucket(
  map: Map<string, Bucket>,
  key: string,
  limit: number,
): void {
  const now = Date.now();
  const bucket = map.get(key);
  if (!bucket || now - bucket.windowStart >= WINDOW_MS) {
    map.set(key, { count: 1, windowStart: now });
    return;
  }
  bucket.count += 1;
  if (bucket.count > limit) {
    throw IntegrationErrors.rateLimited();
  }
}

/** ponytail: in-memory per instance; swap for Redis if multi-region parity needed. */
export function assertVendorLinkPreviewRateLimits(
  integration: IntegrationConfig,
  vendorId: string,
  clientIp: string,
): void {
  checkBucket(
    vendorBuckets,
    vendorId,
    integration.operational.authorizeRateLimitPerChallenge,
  );
  checkBucket(
    ipBuckets,
    clientIp || "unknown",
    integration.operational.authorizeRateLimitPerIp,
  );
}

export function resetVendorLinkPreviewRateLimitsForTests(): void {
  vendorBuckets.clear();
  ipBuckets.clear();
}
