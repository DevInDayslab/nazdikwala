"use client";

import { resolveMediaUrl } from "@/lib/api-client";
import { useAuth } from "@/features/auth/auth-context";
import { userDisplayInitials } from "@/lib/user-display";
import { NotificationsPopover } from "@/components/vendor/notifications-popover";

export function PageHeaderToolbar() {
  const { user, vendor } = useAuth();
  const initials = userDisplayInitials(user, vendor);
  const avatarUrl =
    resolveMediaUrl(user?.profileImageUrl) ??
    resolveMediaUrl(vendor?.imageUrl);

  return (
    <div className="page-header-toolbar">
      <NotificationsPopover />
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
