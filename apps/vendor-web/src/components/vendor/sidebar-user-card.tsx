"use client";

import { useState } from "react";
import { LogOut } from "lucide-react";

import { ConfirmDialog } from "@/components/vendor/confirm-dialog";
import { SidebarStoreCard } from "@/components/vendor/sidebar-store-card";
import type { VendorProfile } from "@/lib/types";

type SidebarUserCardProps = {
  vendor: VendorProfile | null;
  onSignOut: () => void | Promise<void>;
};

export function SidebarUserCard({ vendor, onSignOut }: SidebarUserCardProps) {
  const [confirmOpen, setConfirmOpen] = useState(false);

  function handleLogout() {
    setConfirmOpen(false);
    void onSignOut();
  }

  return (
    <footer className="sidebar-footer">
      <SidebarStoreCard vendor={vendor} />
      <button
        className="sidebar-logout-btn"
        onClick={() => setConfirmOpen(true)}
        type="button"
      >
        <LogOut aria-hidden size={16} strokeWidth={1.75} />
        Log out
      </button>
      <ConfirmDialog
        cancelLabel="Stay signed in"
        confirmLabel="Log out"
        danger
        description="You will need to sign in again to manage orders, catalog, and integrations."
        onCancel={() => setConfirmOpen(false)}
        onConfirm={handleLogout}
        open={confirmOpen}
        title="Log out of Nazdikwala Vendor?"
      />
    </footer>
  );
}
