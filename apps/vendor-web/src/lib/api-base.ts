export const DEV_API_PROXY_PREFIX = "/api/v1";

/** Ensures public API base always includes the `/v1` prefix (Fastify mount). */
export function normalizeApiBaseUrl(raw: string): string {
  const trimmed = raw.trim().replace(/\/+$/, "");
  if (!trimmed) return "http://localhost:8080/v1";
  if (trimmed === DEV_API_PROXY_PREFIX || trimmed.startsWith(`${DEV_API_PROXY_PREFIX}/`)) {
    return DEV_API_PROXY_PREFIX;
  }
  if (trimmed.startsWith("/")) {
    return trimmed === "/v1" ? "/v1" : `${trimmed.replace(/\/+$/, "")}/v1`.replace(/\/\/+v1$/, "/v1");
  }
  if (/\/v1$/i.test(trimmed)) return trimmed;
  return `${trimmed}/v1`;
}

export function resolveUpstreamApiOrigin(raw?: string | null): string | null {
  if (!raw?.trim()) return null;
  const normalized = normalizeApiBaseUrl(raw);
  if (normalized.startsWith("/")) return null;
  try {
    return new URL(normalized).origin;
  } catch {
    return null;
  }
}

export function isLocalDevBrowserHost(host: string): boolean {
  const h = host.toLowerCase();
  if (h === "localhost" || h === "127.0.0.1") return true;
  if (h.startsWith("192.168.")) return true;
  if (h.startsWith("10.")) return true;
  const parts = h.split(".");
  if (parts.length === 4 && parts[0] === "172") {
    const second = Number(parts[1]);
    if (second >= 16 && second <= 31) return true;
  }
  return false;
}

/** Dev: same-origin `/api/v1` proxy avoids browser CORS to Railway or local Fastify. */
export function shouldProxyBrowserApi(
  configuredBase: string,
  pageHost: string,
): boolean {
  if (process.env.NEXT_PUBLIC_API_FORCE_DIRECT === "1") return false;
  if (process.env.NODE_ENV === "production") return false;
  if (!isLocalDevBrowserHost(pageHost)) return false;
  if (
    configuredBase === DEV_API_PROXY_PREFIX ||
    configuredBase === "/v1" ||
    configuredBase.startsWith("/v1/")
  ) {
    return true;
  }
  return configuredBase.startsWith("http");
}

const CONFIGURED_API_BASE = normalizeApiBaseUrl(
  process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8080/v1",
);

export function getConfiguredApiBase(): string {
  return CONFIGURED_API_BASE;
}

export function getApiBase(): string {
  if (typeof window === "undefined") {
    return CONFIGURED_API_BASE;
  }
  if (shouldProxyBrowserApi(CONFIGURED_API_BASE, window.location.hostname)) {
    return DEV_API_PROXY_PREFIX;
  }
  if (
    CONFIGURED_API_BASE === "/v1" ||
    CONFIGURED_API_BASE.startsWith("/v1/")
  ) {
    return DEV_API_PROXY_PREFIX;
  }
  return CONFIGURED_API_BASE;
}

/** Historic export — configured URL, not necessarily the runtime browser base. */
export const API_BASE = CONFIGURED_API_BASE;

export function getApiMediaOrigin(): string {
  const base = getApiBase();
  if (base.startsWith("http")) {
    return base.replace(/\/v1\/?$/i, "");
  }
  if (typeof window !== "undefined") {
    const configuredOrigin = resolveUpstreamApiOrigin(CONFIGURED_API_BASE);
    return configuredOrigin ?? window.location.origin;
  }
  return (
    resolveUpstreamApiOrigin(process.env.API_UPSTREAM_URL) ??
    resolveUpstreamApiOrigin(process.env.NEXT_PUBLIC_API_BASE_URL) ??
    "http://localhost:8080"
  );
}
