/**
 * CORS allowlist for browser clients.
 *
 * `*` in CORS_ORIGINS means "any origin" but we still echo the request Origin —
 * browsers reject `Access-Control-Allow-Origin: *` on requests that send
 * `Authorization` (vendor SSE and API).
 */
export function resolveAllowedCorsOrigin(
  requestOrigin: string | undefined,
  corsOrigins: string[],
): string | null {
  if (!requestOrigin) return null;
  if (corsOrigins.length === 0) return requestOrigin;
  if (corsOrigins.includes("*")) return requestOrigin;
  if (corsOrigins.includes(requestOrigin)) return requestOrigin;
  return null;
}

export function corsHeadersForOrigin(
  requestOrigin: string | undefined,
  corsOrigins: string[],
): Record<string, string> {
  const allowed = resolveAllowedCorsOrigin(requestOrigin, corsOrigins);
  if (!allowed) return {};
  return {
    "Access-Control-Allow-Origin": allowed,
    "Access-Control-Allow-Credentials": "true",
    Vary: "Origin",
  };
}
