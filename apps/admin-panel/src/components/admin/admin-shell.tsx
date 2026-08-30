"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

import { useAuth } from "@/features/auth/auth-context";

const NAV_ITEMS = [
  { href: "/admin", label: "Dashboard", exact: true },
  { href: "/admin/users", label: "Users" },
  { href: "/admin/vendors", label: "Vendors" },
  { href: "/admin/orders", label: "Orders" },
  { href: "/admin/disputes", label: "Disputes" },
  { href: "/admin/payments", label: "Payments" },
  { href: "/admin/delivery", label: "Delivery" },
  { href: "/admin/ads", label: "Ads" },
  { href: "/admin/coupons", label: "Coupons" },
  { href: "/admin/catalogue", label: "Catalogue" },
  { href: "/admin/verticals", label: "Verticals" },
  { href: "/admin/reports", label: "Reports" },
  { href: "/admin/notifications", label: "Notifications" },
  { href: "/admin/analytics", label: "Analytics" },
  { href: "/admin/settings", label: "Settings" },
];

export function AdminShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const { user, logout } = useAuth();

  return (
    <div className="admin-layout">
      <aside className="admin-sidebar">
        <div className="sidebar-brand">
          <p className="eyebrow">Nazdikwala</p>
          <strong>Admin Panel</strong>
        </div>
        <nav className="sidebar-nav">
          {NAV_ITEMS.map((item) => {
            const active = item.exact
              ? pathname === item.href
              : pathname.startsWith(item.href);
            return (
              <Link
                key={item.href}
                className={active ? "nav-link active" : "nav-link"}
                href={item.href}
              >
                {item.label}
              </Link>
            );
          })}
        </nav>
        <div className="sidebar-footer">
          <p className="muted small">
            {user?.email ?? user?.name ?? user?.phone}
          </p>
          <button
            className="secondary-button small"
            onClick={() => void logout()}
            type="button"
          >
            Sign out
          </button>
        </div>
      </aside>
      <div className="admin-content">{children}</div>
    </div>
  );
}
