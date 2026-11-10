/**
 * Billing Baba platform routes are under `/api/v1/integrations/nazdikwala/...`
 * (or `{BILLING_BABA_API_BASE_URL}/integrations/...` when base already includes `/api/v1`).
 */
export function resolveBillingBabaPlatformRequestUrl(
  baseUrl: string,
  path: string,
): string {
  const normalizedPath = path.startsWith('/') ? path : `/${path}`;
  let base = baseUrl.replace(/\/$/, '');

  if (normalizedPath.startsWith('/integrations/')) {
    if (base.endsWith('/api/v1')) {
      return `${base}${normalizedPath}`;
    }
    if (base.endsWith('/v1')) {
      return `${base}${normalizedPath}`;
    }
    if (!base.includes('/api/')) {
      return `${base}/api/v1${normalizedPath}`;
    }
  }

  return `${base}${normalizedPath}`;
}
