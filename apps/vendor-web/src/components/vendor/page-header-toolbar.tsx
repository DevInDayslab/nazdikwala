"use client";

import { NotificationsPopover } from "@/components/vendor/notifications-popover";

export function PageHeaderToolbar() {
  return (
    <div className="page-header-toolbar">
      <NotificationsPopover />
    </div>
  );
}
