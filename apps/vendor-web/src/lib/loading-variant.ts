export type LoadingVariant =
  | "dashboard"
  | "integration"
  | "table"
  | "detail"
  | "form"
  | "content";

export function loadingVariantForPath(pathname: string): LoadingVariant {
  const path = pathname.split("?")[0] ?? "/";
  if (path === "/" || path === "") return "dashboard";
  if (path === "/integrations" || path.startsWith("/integrations/")) {
    return "integration";
  }
  if (/^\/orders\/[^/]+/.test(path)) return "detail";
  if (
    path === "/orders" ||
    path.startsWith("/catalog") ||
    path.startsWith("/messages") ||
    path.startsWith("/bookings") ||
    path.startsWith("/jobs") ||
    path.startsWith("/growth") ||
    path.startsWith("/payment-claims")
  ) {
    return "table";
  }
  if (path.startsWith("/store")) return "form";
  return "content";
}
