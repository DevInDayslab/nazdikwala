import {
  Briefcase,
  CalendarDays,
  LayoutDashboard,
  Link2,
  MessageSquare,
  Package,
  ShoppingBag,
  Store,
  TrendingUp,
  type LucideIcon,
} from "lucide-react";

import type { VendorNavIcon } from "@/lib/vendor-nav";

const ICONS: Record<VendorNavIcon, LucideIcon> = {
  overview: LayoutDashboard,
  orders: ShoppingBag,
  catalog: Package,
  messages: MessageSquare,
  store: Store,
  growth: TrendingUp,
  jobs: Briefcase,
  bookings: CalendarDays,
  integrations: Link2,
};

export function VendorNavLucideIcon({ name }: { name: VendorNavIcon }) {
  const Icon = ICONS[name];
  return (
    <Icon
      aria-hidden
      className="nav-link-icon"
      size={18}
      strokeWidth={1.75}
    />
  );
}
