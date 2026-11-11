/** Optional LAN/staging origin so local dev can link off localhost (hCaptcha). */
export function devLoginAlternateOrigin(): string | null {
  const raw = process.env.NEXT_PUBLIC_DEV_LOGIN_ORIGIN?.trim();
  if (!raw) return null;
  try {
    return new URL(raw).origin;
  } catch {
    return null;
  }
}

export function devLoginAlternateUrl(pathname = "/login"): string | null {
  const origin = devLoginAlternateOrigin();
  if (!origin) return null;
  const path = pathname.startsWith("/") ? pathname : `/${pathname}`;
  return `${origin}${path}`;
}

export function devLoginAlternateHostLabel(): string | null {
  const origin = devLoginAlternateOrigin();
  if (!origin) return null;
  try {
    return new URL(origin).host;
  } catch {
    return null;
  }
}

/** Redirect localhost → LAN origin so hCaptcha can complete (when env is set). */
export function shouldAutoRedirectLocalhostLogin(): boolean {
  if (typeof window === "undefined") return false;
  const host = window.location.hostname;
  if (host !== "localhost" && host !== "127.0.0.1") return false;
  const origin = devLoginAlternateOrigin();
  if (!origin) return false;
  try {
    const alt = new URL(origin);
    return alt.hostname !== "localhost" && alt.hostname !== "127.0.0.1";
  } catch {
    return false;
  }
}

export function buildDevLoginRedirectUrl(): string | null {
  const target = devLoginAlternateUrl("/login");
  if (!target || typeof window === "undefined") return null;
  const next = new URL(target);
  next.search = window.location.search;
  return next.toString();
}
