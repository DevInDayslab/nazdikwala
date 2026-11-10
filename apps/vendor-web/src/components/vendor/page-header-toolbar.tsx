"use client";

import { Bell } from "lucide-react";

import { resolveMediaUrl } from "@/lib/api-client";
import { useAuth } from "@/features/auth/auth-context";
import { userDisplayInitials } from "@/lib/user-display";

export function PageHeaderToolbar() {
  const { user, vendor } = useAuth();
  const initials = userDisplayInitials(user, vendor);
  const avatarUrl =
    resolveMediaUrl(user?.profileImageUrl) ??
    resolveMediaUrl(vendor?.imageUrl);

  return (
    <div className="page-header-toolbar">
      <button
        aria-label="Notifications"
        className="page-header-icon-btn"
        type="button"
      >
        <Bell aria-hidden size={18} strokeWidth={1.75} />
        <span aria-hidden className="page-header-notify-dot" />
      </button>
      {avatarUrl ? (
        // eslint-disable-next-line @next/next/no-img-element
        <img alt="" className="page-header-avatar" src={avatarUrl} />
      ) : (
        <div aria-hidden className="page-header-avatar initials">
          {initials}
        </div>
      )}
    </div>
  );
}
