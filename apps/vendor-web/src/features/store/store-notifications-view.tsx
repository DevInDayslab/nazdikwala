"use client";

import { useState } from "react";

import {
  ErrorState,
  PageBackNav,
  PageHeader,
  Panel,
  ToggleSwitch,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { paintThenSync } from "@/lib/optimistic";
import { updateVendorProfile } from "@/lib/vendor-api";

export function StoreNotificationsView() {
  const { vendor, setVendorProfile } = useAuth();
  const [error, setError] = useState<string | null>(null);

  function patch(partial: {
    orderPopupAlertsEnabled?: boolean;
    orderInboxNotificationsEnabled?: boolean;
  }) {
    if (!vendor) return;
    const previous = vendor;
    setError(null);
    paintThenSync(
      () => setVendorProfile({ ...vendor, ...partial }),
      () => updateVendorProfile(partial),
      () => setVendorProfile(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  const popupOn = vendor?.orderPopupAlertsEnabled !== false;
  const inboxOn = vendor?.orderInboxNotificationsEnabled !== false;

  return (
    <>
      <PageBackNav href="/store" label="Back to store" />
      <PageHeader
        title="Notifications"
        description="Control on-screen order alerts and inbox items for this shop."
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel title="Orders">
        <MotionPrefRow
          checked={popupOn}
          description="Shows a dialog on Overview and other pages when a customer places a new order that needs your acceptance."
          label="On-screen order alerts"
          onChange={(next) => void patch({ orderPopupAlertsEnabled: next })}
        />
        <MotionPrefRow
          checked={inboxOn}
          description="Adds new order and payment updates to the notification bell (and push, when configured)."
          label="Order notifications in bell"
          onChange={(next) => void patch({ orderInboxNotificationsEnabled: next })}
        />
      </Panel>
    </>
  );
}

function MotionPrefRow({
  checked,
  description,
  disabled,
  label,
  onChange,
}: {
  checked: boolean;
  description: string;
  disabled?: boolean;
  label: string;
  onChange: (next: boolean) => void;
}) {
  return (
    <div className="pref-row">
      <div className="pref-row-copy">
        <p className="pref-row-label">{label}</p>
        <p className="muted small">{description}</p>
      </div>
      <ToggleSwitch
        checked={checked}
        disabled={disabled}
        label={label}
        onChange={onChange}
      />
    </div>
  );
}
