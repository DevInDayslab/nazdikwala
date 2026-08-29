"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect } from "react";

import {
  ErrorBlock,
} from "@/components/ui";
import { useAuth } from "@/lib/auth";
import styles from "./admin-shell.module.css";

const NAV_ITEMS = [
  { href: "/", label: "Dashboard" },
  { href: "/users", label: "Users" },
  { href: "/vendors", label: "Vendors" },
  { href: "/delivery", label: "Delivery Partners" },
  { href: "/orders", label: "Orders" },
  { href: "/payments", label: "Payments" },
  { href: "/refunds", label: "Refunds & Disputes" },
  { href: "/ads", label: "Ads" },
  { href: "/coupons", label: "Coupons" },
  { href: "/catalog", label: "Master Products" },
  { href: "/categories", label: "Categories" },
  { href: "/jobs", label: "Jobs & Services" },
  { href: "/reports", label: "Reports" },
  { href: "/notifications", label: "Notifications" },
  { href: "/whatsapp", label: "WhatsApp" },
  { href: "/settings", label: "Settings" },
  { href: "/audit", label: "Audit Logs" },
];

export function AdminShell({ children }: { children: React.ReactNode }) {
  const { user, logout, isReady, token } = useAuth();
  const router = useRouter();
  const pathname = usePathname();

  useEffect(() => {
    if (pathname === "/login") {
      router.replace("/");
    }
  }, [pathname, router]);

  if (!isReady) {
    return <div className={styles.loading}>Loading…</div>;
  }

  if (pathname === "/login") {
    return <div className={styles.loading}>Opening dashboard…</div>;
  }

  if (!token) {
    return (
      <div className={styles.shell}>
        <main className={styles.main}>
          <ErrorBlock message="Admin sign-in failed. Start the backend API and refresh this page." />
        </main>
      </div>
    );
  }

  return (
    <div className={styles.shell}>
      <aside className={styles.sidebar}>
        <div className={styles.brand}>
          <strong>Nazdikwala</strong>
          <span>Admin</span>
        </div>
        <nav className={styles.nav}>
          {NAV_ITEMS.map((item) => (
            <Link
              key={item.href}
              href={item.href}
              className={
                pathname === item.href ||
                (item.href !== "/" && pathname.startsWith(item.href))
                  ? styles.navActive
                  : styles.navLink
              }
            >
              {item.label}
            </Link>
          ))}
        </nav>
        {user ? (
          <div className={styles.sidebarFooter}>
            <div className={styles.userMeta}>
              <span>{user.name ?? "Admin"}</span>
              <small>{user.phone.replace(/^\+91/, "")}</small>
            </div>
            <button type="button" className={styles.logoutBtn} onClick={logout}>
              Sign out
            </button>
          </div>
        ) : null}
      </aside>
      <main className={styles.main}>{children}</main>
    </div>
  );
}
