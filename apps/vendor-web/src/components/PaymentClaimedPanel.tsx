"use client";

import { useMemo, useState } from "react";

import { getApiErrorMessage, resolveMediaUrl } from "@/lib/api-client";
import { confirmPayment } from "@/lib/vendor-api";

type PaymentScreenshot = {
  assetId: string;
  url: string | null;
  mimeType: string;
  status: string;
};

type PaymentConfirmation = {
  status: string;
  screenshotAssetId: string | null;
  screenshot: PaymentScreenshot | null;
  claimedAt: string;
  capturedAt: string | null;
};

export type VendorOrderPaymentView = {
  id: string;
  orderNumber: string;
  vendorId: string;
  paymentStatus: string;
  totalAmountMinor: number;
  paymentConfirmation: PaymentConfirmation | null;
};

export function PaymentClaimedPanel({
  order,
  onConfirmed,
  onDenied,
}: {
  order: VendorOrderPaymentView;
  onConfirmed?: () => void;
  onDenied?: () => void;
}) {
  const [hidden, setHidden] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const amountLabel = useMemo(() => {
    return `₹${(order.totalAmountMinor / 100).toFixed(2)}`;
  }, [order.totalAmountMinor]);

  const screenshotUrl = resolveMediaUrl(
    order.paymentConfirmation?.screenshot?.url
      ? `${order.paymentConfirmation.screenshot.url}${
          order.paymentConfirmation.screenshot.url.includes("?") ? "&" : "?"
        }vendorId=${order.vendorId}`
      : null,
  );

  function settle(received: boolean, onDone?: () => void) {
    setError(null);
    setHidden(true);
    void confirmPayment(order.id, order.vendorId, received)
      .then(() => onDone?.())
      .catch((err: unknown) => {
        setHidden(false);
        setError(getApiErrorMessage(err));
      });
  }

  if (hidden) return null;

  return (
    <section className="panel">
      <h2>Payment claimed</h2>
      <p className="muted">
        Order <strong>{order.orderNumber}</strong> • {amountLabel}
      </p>
      <p className="muted small">Status: {order.paymentStatus}</p>
      {screenshotUrl ? (
        <div style={{ margin: "16px 0" }}>
          <p className="muted small">Customer screenshot</p>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            alt="Customer payment screenshot"
            src={screenshotUrl}
            style={{ maxHeight: 360, maxWidth: "100%", borderRadius: 8 }}
          />
        </div>
      ) : (
        <p className="muted small">No screenshot attached.</p>
      )}
      {error ? <p className="form-error">{error}</p> : null}
      <div className="actions-row">
        <button
          className="primary-button"
          onClick={() => settle(true, onConfirmed)}
          type="button"
        >
          Payment Received
        </button>
        <button
          className="secondary-button"
          onClick={() => settle(false, onDenied)}
          type="button"
        >
          Not received
        </button>
      </div>
    </section>
  );
}
