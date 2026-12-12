"use client";

import { useMemo, useState } from "react";

import { getApiErrorMessage, resolveMediaUrl } from "@/lib/api-client";
import { confirmPayment } from "@/lib/vendor-api";
import { paymentStatusLabel } from "@/lib/vendor-order-detail";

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
  onSettleFailed,
  className,
  floating = false,
}: {
  order: VendorOrderPaymentView;
  onConfirmed?: () => void;
  onDenied?: () => void;
  onSettleFailed?: () => void;
  className?: string;
  floating?: boolean;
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
    onDone?.();
    setHidden(true);
    void confirmPayment(order.id, order.vendorId, received).catch((err: unknown) => {
      setHidden(false);
      setError(getApiErrorMessage(err));
      onSettleFailed?.();
    });
  }

  if (hidden) return null;

  const panelClass = floating
    ? `modal-card payment-claimed-panel payment-claimed-modal${
        className ? ` ${className}` : ""
      }`
    : className
      ? `panel payment-claimed-panel ${className}`
      : "panel payment-claimed-panel";

  const panel = (
    <section
      aria-labelledby={floating ? "payment-claimed-title" : undefined}
      aria-modal={floating ? true : undefined}
      className={panelClass}
      onClick={floating ? (event) => event.stopPropagation() : undefined}
      role={floating ? "dialog" : undefined}
    >
      <p className="panel-kicker">Payment verification</p>
      <h2 className="payment-claimed-title" id={floating ? "payment-claimed-title" : undefined}>
        Payment claimed
      </h2>
      <div className="payment-claimed-body">
        <p className="muted payment-claimed-line">
          Order <strong>{order.orderNumber}</strong> • {amountLabel}
        </p>
        <p className="muted small payment-claimed-line">
          Status: {paymentStatusLabel(order.paymentStatus)}
        </p>
        {screenshotUrl ? (
          <div className="payment-claimed-screenshot">
            <p className="muted small">Customer screenshot</p>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              alt="Customer payment screenshot"
              className="payment-claimed-screenshot-img"
              src={screenshotUrl}
            />
          </div>
        ) : (
          <p className="payment-claimed-empty muted small">No screenshot attached.</p>
        )}
        {error ? <p className="form-error">{error}</p> : null}
      </div>
      <div className="payment-claimed-actions">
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

  if (!floating) return panel;

  return (
    <div
      className="modal-backdrop modal-backdrop-elevated payment-claimed-backdrop"
      role="presentation"
    >
      {panel}
    </div>
  );
}
