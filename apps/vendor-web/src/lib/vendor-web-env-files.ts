import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

import { normalizeApiBaseUrl } from "./api-base";

function originFromEnvUrl(raw?: string): string | null {
  if (!raw?.trim()) return null;
  const normalized = normalizeApiBaseUrl(raw);
  if (normalized.startsWith("/")) return null;
  try {
    return new URL(normalized).origin;
  } catch {
    return null;
  }
}

function parseEnvLines(text: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const line of text.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    const eq = trimmed.indexOf("=");
    if (eq <= 0) continue;
    const key = trimmed.slice(0, eq).trim();
    let value = trimmed.slice(eq + 1).trim();
    if (
      (value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"))
    ) {
      value = value.slice(1, -1);
    }
    out[key] = value;
  }
  return out;
}

/** Next.js may evaluate `next.config` before `process.env` is populated — read `.env` from disk. */
export function resolveApiUpstreamFromVendorWebEnvFiles(
  projectRoot = process.cwd(),
): string | null {
  for (const name of [".env.local", ".env"]) {
    const file = join(projectRoot, name);
    if (!existsSync(file)) continue;
    const vars = parseEnvLines(readFileSync(file, "utf8"));
    const origin =
      originFromEnvUrl(vars.API_UPSTREAM_URL) ??
      originFromEnvUrl(vars.NEXT_PUBLIC_API_BASE_URL);
    if (origin) return origin;
  }
  return null;
}

export function resolveDevProxyUpstream(projectRoot = process.cwd()): string {
  const fromProcess =
    originFromEnvUrl(process.env.API_UPSTREAM_URL) ??
    originFromEnvUrl(process.env.NEXT_PUBLIC_API_BASE_URL);
  if (fromProcess) return fromProcess;

  const fromDisk = resolveApiUpstreamFromVendorWebEnvFiles(projectRoot);
  if (fromDisk) return fromDisk;

  return "http://127.0.0.1:8080";
}
