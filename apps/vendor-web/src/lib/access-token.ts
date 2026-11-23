function jwtExpiresAtEpochSeconds(token: string): number | null {
  const parts = token.split(".");
  if (parts.length < 2) return null;
  try {
    const payload = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const padded = payload.padEnd(payload.length + ((4 - (payload.length % 4)) % 4), "=");
    const json = JSON.parse(atob(padded)) as { exp?: unknown };
    const exp = json.exp;
    if (typeof exp === "number" && Number.isFinite(exp)) return exp;
  } catch {
    return null;
  }
  return null;
}

export function accessTokenNeedsRefresh(
  token: string | null | undefined,
  refreshLeadTimeSeconds = 120,
): boolean {
  if (!token?.trim()) return true;
  const exp = jwtExpiresAtEpochSeconds(token);
  if (exp == null) return false;
  const now = Math.floor(Date.now() / 1000);
  return now + refreshLeadTimeSeconds >= exp;
}
