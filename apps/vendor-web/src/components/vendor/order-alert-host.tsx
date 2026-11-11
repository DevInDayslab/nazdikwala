"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useCallback, useEffect, useRef, useState } from "react";
import { BellRing, X } from "lucide-react";

import {
  asArray,
  asNumber,
  asRecord,
  asString,
  formatMinor,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import {
  acceptOrder,
  getOrder,
  rejectOrder,
} from "@/lib/vendor-api";
import { subscribeSse } from "@/lib/sse";

type PendingAlert = {
  orderId: string;
  orderNumber: string;
  customerName: string;
  totalMinor: number;
  itemCount: number;
};

function customerNameFromOrder(order: Record<string, unknown>) {
  const customer = asRecord(order.customer);
  return asString(customer?.name || order.customerName, "Customer");
}

export function OrderAlertHost() {
  const { vendor } = useAuth();
  const router = useRouter();
  const pathname = usePathname();
  const [alert, setAlert] = useState<PendingAlert | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const shownRef = useRef(new Set<string>());
  const pathnameRef = useRef(pathname);

  useEffect(() => {
    pathnameRef.current = pathname;
  }, [pathname]);

  const popupEnabled = vendor?.orderPopupAlertsEnabled !== false;

  const openForOrder = useCallback(
    async (orderId: string, orderStatus: string) => {
      if (!popupEnabled || !vendor?.id) return;
      if (orderStatus !== "PENDING_VENDOR_ACCEPTANCE") return;
      if (shownRef.current.has(orderId)) return;
      if (pathnameRef.current === `/orders/${orderId}`) return;

      try {
        const order = await getOrder(orderId);
        const status = asString(order.orderStatus);
        if (status !== "PENDING_VENDOR_ACCEPTANCE") return;

        shownRef.current.add(orderId);
        const items = asArray(order.items);
        setError(null);
        setAlert({
          orderId,
          orderNumber: asString(order.orderNumber, "New order"),
          customerName: customerNameFromOrder(order),
          totalMinor: asNumber(order.totalAmountMinor),
          itemCount: items.length,
        });
      } catch {
        // popup must not break the dashboard
      }
    },
    [popupEnabled, vendor?.id],
  );

  useEffect(() => {
    if (!vendor?.id || !popupEnabled) return;
    return subscribeSse("/vendors/me/events", (event) => {
      const type = asString(event.type);
      const orderId = asString(event.orderId);
      const orderStatus = asString(event.orderStatus);
      if (!orderId) return;
      if (type !== "order.created" && type !== "order.updated") return;
      if (type === "order.created") {
        void openForOrder(orderId, orderStatus);
      }
    });
  }, [openForOrder, popupEnabled, vendor?.id]);

  function dismiss() {
    setAlert(null);
    setError(null);
  }

  async function runReject() {
    if (!alert || !vendor?.id) return;
    setBusy(true);
    setError(null);
    try {
      await rejectOrder(vendor.id, alert.orderId);
      dismiss();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  async function runAccept() {
    if (!alert || !vendor?.id) return;
    setBusy(true);
    setError(null);
    try {
      await acceptOrder(vendor.id, alert.orderId);
      dismiss();
      router.push(`/orders/${alert.orderId}`);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  if (!alert) return null;

  return (
    <div className="order-alert-layer" role="presentation">
      <MotionSafeBackdrop onDismiss={dismiss} />
      <OrderAlertCard
        alert={alert}
        busy={busy}
        error={error}
        onAccept={() => void runAccept()}
        onDismiss={dismiss}
        onReject={() => void runReject()}
        onView={() => {
          dismiss();
          router.push(`/orders/${alert.orderId}`);
        }}
      />
    </div>
  );
}

function MotionSafeBackdrop({ onDismiss }: { onDismiss: () => void }) {
  return (
    <button
      aria-label="Dismiss order alert"
      className="order-alert-backdrop"
      onClick={onDismiss}
      type="button"
    />
  );
}

function OrderAlertCard({
  alert,
  busy,
  error,
  onAccept,
  onDismiss,
  onReject,
  onView,
}: {
  alert: PendingAlert;
  busy: boolean;
  error: string | null;
  onAccept: () => void;
  onDismiss: () => void;
  onReject: () => void;
  onView: () => void;
}) {
  return (
    <div
      aria-labelledby="order-alert-title"
      aria-modal="true"
      className="order-alert-card"
      role="dialog"
    >
      <div className="order-alert-card-head">
        <span aria-hidden className="order-alert-icon">
          <BellRing size={22} strokeWidth={1.75} />
        </span>
        <div>
          <p className="order-alert-eyebrow">New order</p>
          <h2 id="order-alert-title">{alert.orderNumber}</h2>
        </div>
        <button
          aria-label="Close"
          className="secondary-button small order-alert-close"
          disabled={busy}
          onClick={onDismiss}
          type="button"
        >
          <X size={18} strokeWidth={1.75} />
        </button>
      </div>
      <p className="order-alert-body">
        <strong>{alert.customerName}</strong> placed an order · {alert.itemCount}{" "}
        item{alert.itemCount === 1 ? "" : "s"} · {formatMinor(alert.totalMinor)}
      </p>
      {error ? <p className="form-error small">{error}</p> : null}
      <div className="order-alert-actions">
        <button
          className="secondary-button small"
          disabled={busy}
          onClick={onReject}
          type="button"
        >
          Decline
        </button>
        <button
          className="secondary-button small"
          disabled={busy}
          onClick={onView}
          type="button"
        >
          View details
        </button>
        <button
          className="primary-button small"
          disabled={busy}
          onClick={onAccept}
          type="button"
        >
          Accept
        </button>
      </div>
      <p className="muted small order-alert-foot">
        Turn off in{" "}
        <Link href="/store/notifications" onClick={onDismiss}>
          Store → Notifications
        </Link>
      </p>
    </div>
  );
}
