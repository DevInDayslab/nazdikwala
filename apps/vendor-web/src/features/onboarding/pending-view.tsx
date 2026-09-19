"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";

import { useAuth } from "@/features/auth/auth-context";
import { PageHeader, Panel } from "@/components/vendor/ui";
import { vendorHomeDestination } from "@/lib/vendor-home";

export function PendingVerificationView() {
  const router = useRouter();
  const { isAuthenticated, isLoading, vendor, refreshVendor, logout } = useAuth();

  useEffect(() => {
    if (isLoading) return;
    if (!isAuthenticated) {
      router.replace("/login");
      return;
    }
    const dest = vendorHomeDestination(vendor);
    if (dest !== "/pending") router.replace(dest);
  }, [isAuthenticated, isLoading, router, vendor]);

  useEffect(() => {
    const timer = window.setInterval(() => {
      void refreshVendor();
    }, 8000);
    return () => window.clearInterval(timer);
  }, [refreshVendor]);

  if (isLoading || !isAuthenticated || vendorHomeDestination(vendor) !== "/pending") {
    return (
      <main className="login-page">
        <p className="muted">Loading…</p>
      </main>
    );
  }

  return (
    <main className="login-page">
      <div style={{ width: "min(520px, 100%)" }}>
        <PageHeader
          title={`${vendor?.name ?? "Your shop"} is under review`}
          description="Admin verification is required before the dashboard opens. This is the same gate as the vendor app."
        />
        <Panel>
          <p className="muted">
            Status: <strong>{vendor?.verificationStatus ?? "PENDING"}</strong>
          </p>
          <p className="muted small" style={{ marginTop: 12 }}>
            Keep this tab open. We check verification every few seconds.
          </p>
          <div className="actions-row" style={{ marginTop: 24 }}>
            <button className="secondary-button" onClick={() => void refreshVendor()} type="button">
              Refresh now
            </button>
            <button className="secondary-button" onClick={() => void logout()} type="button">
              Sign out
            </button>
          </div>
        </Panel>
      </div>
    </main>
  );
}
