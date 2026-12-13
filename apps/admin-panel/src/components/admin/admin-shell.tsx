"use client";

import { useEffect } from "react";
import Link from "next/link";

import { BrandLogo } from "@/components/brand-logo";
import { usePathname, useRouter, useSearchParams } from "next/navigation";

import { LoadingState } from "@/components/admin/ui";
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
  { href: "/admin/banners", label: "Home banners" },
  { href: "/admin/coupons", label: "Coupons" },
  { href: "/admin/catalogue", label: "Catalogue" },
  { href: "/admin/catalogue?tab=listings", label: "Custom listings" },
  { href: "/admin/verticals", label: "Verticals" },
  { href: "/admin/reports", label: "Reports" },
  { href: "/admin/notifications", label: "Notifications" },
  { href: "/admin/analytics", label: "Analytics" },
  { href: "/admin/settings", label: "Settings" },
];

function isNavActive(
  item: { href: string; exact?: boolean },
  pathname: string,
  searchParams: { get: (key: string) => string | null },
) {
  const [path, query] = item.href.split("?");
  if (item.exact) return pathname === path;
  if (query) {
    const params = new URLSearchParams(query);
    if (pathname !== path) return false;
    return [...params.entries()].every(
      ([key, value]) => searchParams.get(key) === value,
    );
  }
  if (path === "/admin/catalogue" && searchParams.get("tab") === "requests") {
    return false;
  }
  return pathname.startsWith(path);
}

export function AdminShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const searchParams = useSearchParams();
  const { user, logout, isAuthenticated, isLoading } = useAuth();

  useEffect(() => {
    if (!isLoading && !isAuthenticated) {
      router.replace("/admin/login");
    }
  }, [isAuthenticated, isLoading, router]);

  if (!isLoading && !isAuthenticated) {
    return null;
  }

  return (
    <div className="admin-layout">
      <aside className="admin-sidebar">
        <div className="sidebar-brand">
          <BrandLogo className="brand-logo" height={32} />
          <strong>Admin Panel</strong>
        </div>
        <nav className="sidebar-nav">
          {NAV_ITEMS.map((item) => {
            const active = isNavActive(item, pathname, searchParams);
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
      <div className="admin-content">
        {isLoading ? <LoadingState variant="dashboard" /> : children}
      </div>
    </div>
  );
}
