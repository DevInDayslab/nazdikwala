"use client";

import { Activity, KeyRound, RefreshCw, Unplug } from "lucide-react";

import { BusyButtonLabel } from "@/components/vendor/ui";

type BusyKind = "idle" | "resync" | "disconnect" | string;

export function BillingBabaConnectedToolbar({
  busyKind,
  className,
  isBusy,
  onDisconnect,
  onResync,
  onTestConnection,
  onRotateCredentials,
  showRotate,
}: {
  busyKind: BusyKind;
  className?: string;
  isBusy: boolean;
  onDisconnect: () => void;
  onResync: () => void;
  onTestConnection: () => void;
  onRotateCredentials: () => void;
  showRotate: boolean;
}) {
  return (
    <div className={className}>
      <button
        className="integration-action-btn integration-action-btn--info"
        disabled={isBusy}
        onClick={onTestConnection}
        type="button"
      >
        <Activity
          aria-hidden
          className="integration-action-btn-icon"
          size={15}
          strokeWidth={1.75}
        />
        <BusyButtonLabel
          busy={busyKind === "ping"}
          busyLabel="Testing…"
          label="Test connection"
        />
      </button>
      {showRotate ? (
        <button
          className="integration-action-btn integration-action-btn--info"
          disabled={isBusy}
          onClick={onRotateCredentials}
          type="button"
        >
          <KeyRound
            aria-hidden
            className="integration-action-btn-icon"
            size={15}
            strokeWidth={1.75}
          />
          <BusyButtonLabel
            busy={busyKind === "rotate"}
            busyLabel="Rotating…"
            label="Rotate credentials"
          />
        </button>
      ) : null}
      <button
        className="integration-action-btn integration-action-btn--info"
        disabled={isBusy}
        onClick={onResync}
        type="button"
      >
        <RefreshCw
          aria-hidden
          className="integration-action-btn-icon"
          size={15}
          strokeWidth={1.75}
        />
        <BusyButtonLabel
          busy={busyKind === "resync"}
          busyLabel="Syncing…"
          label="Resync"
        />
      </button>
      <button
        className="integration-action-btn integration-action-btn--danger"
        disabled={isBusy}
        onClick={onDisconnect}
        type="button"
      >
        <Unplug
          aria-hidden
          className="integration-action-btn-icon"
          size={15}
          strokeWidth={1.75}
        />
        <BusyButtonLabel
          busy={busyKind === "disconnect"}
          busyLabel="Disconnecting…"
          label="Disconnect"
        />
      </button>
    </div>
  );
}
