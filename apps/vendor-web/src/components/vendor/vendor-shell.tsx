"use client";

import { useEffect } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";

import { LoadingState } from "@/components/vendor/ui";
import { useAuth } from "@/features/auth/auth-context";
import { vendorHomeDestination } from "@/lib/vendor-home";

const NAV_ITEMS = [
  { href: "/", label: "Overview", exact: true },
  { href: "/orders", label: "Orders" },
  { href: "/catalog", label: "Catalog" },
  { href: "/messages", label: "Messages" },
  { href: "/store", label: "Store" },
  { href: "/growth", label: "Growth" },
  { href: "/jobs", label: "Jobs" },
  { href: "/bookings", label: "Bookings" },
];

export function VendorShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { user, vendor, logout, isAuthenticated, isLoading } = useAuth();

  useEffect(() => {
    if (isLoading) return;
    if (!isAuthenticated) {
      router.replace("/login");
      return;
    }
    const dest = vendorHomeDestination(vendor);
    if (dest !== "/") {
      router.replace(dest);
    }
  }, [isAuthenticated, isLoading, router, vendor]);

  if (isLoading || !isAuthenticated || vendorHomeDestination(vendor) !== "/") {
    return (
      <main className="login-page">
        <LoadingState />
      </main>
    );
  }

  return (
    <div className="vendor-layout">
      <aside className="vendor-sidebar">
        <div className="sidebar-brand">
          <p className="eyebrow">Nazdikwala</p>
          <strong>{vendor?.name ?? "Vendor Panel"}</strong>
        </div>
        <nav className="sidebar-nav">
          {NAV_ITEMS.map((item) => {
            const active = item.exact
              ? pathname === item.href
              : pathname === item.href || pathname.startsWith(`${item.href}/`);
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
          <p className="muted small">{user?.phone ?? user?.name}</p>
          <button
            className="secondary-button small"
            onClick={() => void logout()}
            type="button"
          >
            Sign out
          </button>
        </div>
      </aside>
      <div className="vendor-content">{children}</div>
    </div>
  );
}
