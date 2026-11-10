"use client";

import { useEffect, useState } from "react";
import { Menu, X } from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";

import { PageHeaderToolbar } from "@/components/vendor/page-header-toolbar";
import { VendorNavLucideIcon } from "@/components/vendor/vendor-nav-lucide";
import { SidebarStoreCard } from "@/components/vendor/sidebar-store-card";
import { SidebarUserCard } from "@/components/vendor/sidebar-user-card";
import { VendorShellSkeleton } from "@/components/vendor/vendor-shell-skeleton";
import { useAuth } from "@/features/auth/auth-context";
import { VENDOR_NAV_ITEMS } from "@/lib/vendor-nav";
import { vendorHomeDestination } from "@/lib/vendor-home";

export function VendorShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { user, vendor, logout, isAuthenticated, isLoading } = useAuth();
  const [navOpen, setNavOpen] = useState(false);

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

  useEffect(() => {
    setNavOpen(false);
  }, [pathname]);

  useEffect(() => {
    if (!navOpen) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      document.body.style.overflow = previous;
    };
  }, [navOpen]);

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") setNavOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);

  if (!isLoading && !isAuthenticated) {
    return null;
  }

  if (isLoading || vendorHomeDestination(vendor) !== "/") {
    return <VendorShellSkeleton />;
  }

  return (
    <div className="vendor-layout">
      {navOpen ? (
        <button
          aria-label="Close navigation menu"
          className="vendor-sidebar-backdrop"
          onClick={() => setNavOpen(false)}
          type="button"
        />
      ) : null}

      <aside
        className={navOpen ? "vendor-sidebar is-open" : "vendor-sidebar"}
        id="vendor-sidebar"
      >
        <div className="sidebar-brand">
          <p className="sidebar-logo" aria-label="Nazdikwala">
            <span className="logo-nazdik">nazdik</span>
            <span className="logo-wala">wala</span>
          </p>
          <button
            aria-label="Close menu"
            className="sidebar-close-btn"
            onClick={() => setNavOpen(false)}
            type="button"
          >
            <X size={20} strokeWidth={1.75} />
          </button>
        </div>
        <SidebarStoreCard vendor={vendor} />
        <nav aria-label="Vendor" className="sidebar-nav">
          {VENDOR_NAV_ITEMS.map((item) => {
            const active = item.exact
              ? pathname === item.href
              : pathname === item.href || pathname.startsWith(`${item.href}/`);
            return (
              <Link
                key={item.href}
                className={active ? "nav-link active" : "nav-link"}
                href={item.href}
                onClick={() => setNavOpen(false)}
              >
                <VendorNavLucideIcon name={item.icon} />
                <span>{item.label}</span>
              </Link>
            );
          })}
        </nav>
        <SidebarUserCard
          onSignOut={() => void logout()}
          user={user}
          vendor={vendor}
        />
      </aside>

      <div className="vendor-main">
        <header className="vendor-mobile-bar">
          <button
            aria-controls="vendor-sidebar"
            aria-expanded={navOpen}
            aria-label="Open menu"
            className="vendor-mobile-menu-btn"
            onClick={() => setNavOpen(true)}
            type="button"
          >
            <Menu size={22} strokeWidth={1.75} />
          </button>
          <p className="vendor-mobile-title sidebar-logo" aria-hidden>
            <span className="logo-nazdik">nazdik</span>
            <span className="logo-wala">wala</span>
          </p>
          <PageHeaderToolbar />
        </header>
        <div className="vendor-content">
          <div className="vendor-page-frame">{children}</div>
        </div>
      </div>
    </div>
  );
}
