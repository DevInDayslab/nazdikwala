"use client";

import { useState } from "react";
import { LogOut } from "lucide-react";

import { ConfirmDialog } from "@/components/vendor/confirm-dialog";
import { MediaThumb } from "@/components/vendor/media-thumb";
import type { AuthUser, VendorProfile } from "@/lib/types";
import {
  sidebarAccountSubtitle,
  sidebarAccountTitle,
  userDisplayInitials,
} from "@/lib/user-display";

type SidebarUserCardProps = {
  user: AuthUser | null;
  vendor: VendorProfile | null;
  onSignOut: () => void | Promise<void>;
};

export function SidebarUserCard({
  user,
  vendor,
  onSignOut,
}: SidebarUserCardProps) {
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [busy, setBusy] = useState(false);
  const title = sidebarAccountTitle(user, vendor);
  const subtitle = sidebarAccountSubtitle(user, vendor);
  const initials = userDisplayInitials(user, vendor);
  const avatarImageUrl = user?.profileImageUrl ?? vendor?.imageUrl ?? null;

  async function handleLogout() {
    setBusy(true);
    try {
      await onSignOut();
      setConfirmOpen(false);
    } finally {
      setBusy(false);
    }
  }

  return (
    <footer className="sidebar-footer">
      <div className="sidebar-user-card">
        <MediaThumb
          className="sidebar-user-avatar"
          fallback="initials"
          imageUrl={avatarImageUrl}
          initials={initials}
        />
        <div className="sidebar-user-meta">
          <strong>{title}</strong>
          <span>{subtitle}</span>
        </div>
        <button
          className="sidebar-logout-btn"
          onClick={() => setConfirmOpen(true)}
          type="button"
        >
          <LogOut aria-hidden size={16} strokeWidth={1.75} />
          Log out
        </button>
      </div>
      <ConfirmDialog
        busy={busy}
        cancelLabel="Stay signed in"
        confirmLabel="Log out"
        danger
        description="You will need to sign in again to manage orders, catalog, and integrations."
        onCancel={() => setConfirmOpen(false)}
        onConfirm={() => void handleLogout()}
        open={confirmOpen}
        title="Log out of Nazdikwala Vendor?"
      />
    </footer>
  );
}
