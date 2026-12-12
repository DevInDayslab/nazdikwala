export type VendorNavIcon =
  | "overview"
  | "orders"
  | "catalog"
  | "messages"
  | "store"
  | "growth"
  | "jobs"
  | "bookings"
  | "integrations";

export type VendorNavItem = {
  href: string;
  label: string;
  icon: VendorNavIcon;
  exact?: boolean;
};

export const VENDOR_NAV_ITEMS: VendorNavItem[] = [
  { href: "/", label: "Overview", icon: "overview", exact: true },
  { href: "/orders", label: "Orders", icon: "orders" },
  { href: "/catalog", label: "Catalog", icon: "catalog" },
  { href: "/messages", label: "Messages", icon: "messages" },
  { href: "/store", label: "Store", icon: "store" },
  { href: "/growth", label: "Growth", icon: "growth" },
  { href: "/jobs", label: "Jobs", icon: "jobs" },
  { href: "/bookings", label: "Bookings", icon: "bookings" },
  { href: "/integrations", label: "Integrations", icon: "integrations" },
];
