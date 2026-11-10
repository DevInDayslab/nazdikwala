import type { FastifyRequest } from "fastify";

export function requestPublicOrigin(request: FastifyRequest): string | undefined {
  const proto =
    (request.headers["x-forwarded-proto"] as string | undefined) ?? "https";
  const host =
    (request.headers["x-forwarded-host"] as string | undefined) ??
    (request.headers.host as string | undefined);
  if (!host?.trim()) return undefined;
  return `${proto}://${host.trim()}`.replace(/\/$/, "");
}

/** Turns `/v1/media/...` paths into browser-loadable absolute URLs. */
export function toAbsolutePublicMediaUrl(
  origin: string | undefined,
  url: string | null | undefined,
): string | null {
  if (!url?.trim()) return null;
  const trimmed = url.trim();
  if (/^https?:\/\//i.test(trimmed)) return trimmed;
  if (!origin?.trim()) return trimmed;
  const base = origin.replace(/\/$/, "");
  const path = trimmed.startsWith("/") ? trimmed : `/${trimmed}`;
  return `${base}${path}`;
}
