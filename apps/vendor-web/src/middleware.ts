import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

const PUBLIC_PATHS = ["/login"];

/** Logo and icon files the sign-in page needs before there is a session. */
const PUBLIC_FILES = new Set([
  "/icon.png",
  "/apple-icon.png",
  "/gloxal-logo.png",
  "/gloxal-wordmark.png",
]);

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // Dev HMR WebSockets (`/_next/hmr`, turbopack, webpack) must not hit auth middleware.
  if (
    pathname.startsWith("/_next/") ||
    pathname === "/favicon.ico" ||
    PUBLIC_FILES.has(pathname)
  ) {
    return NextResponse.next();
  }

  // Next.js rewrites proxy browser `/api/v1/*` to the Fastify API — never auth-gate these.
  if (
    pathname === "/api/v1" ||
    pathname.startsWith("/api/v1/") ||
    pathname === "/v1" ||
    pathname.startsWith("/v1/")
  ) {
    return NextResponse.next();
  }

  const hasSession = request.cookies.get("vendor_session")?.value === "1";

  if (PUBLIC_PATHS.some((path) => pathname === path || pathname.startsWith(`${path}/`))) {
    if (hasSession) {
      return NextResponse.redirect(new URL("/", request.url));
    }
    return NextResponse.next();
  }

  if (!hasSession) {
    const loginUrl = new URL("/login", request.url);
    loginUrl.searchParams.set("next", pathname);
    return NextResponse.redirect(loginUrl);
  }

  return NextResponse.next();
}

export const config = {
  matcher: ["/((?!_next|favicon.ico).*)"],
};
