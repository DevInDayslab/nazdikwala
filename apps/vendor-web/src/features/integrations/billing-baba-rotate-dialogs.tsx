"use client";

import { useEffect, useState } from "react";

type BillingBabaRotateConfirmDialogProps = {
  open: boolean;
  busy: boolean;
  onCancel: () => void;
  onConfirm: () => void;
};

export function BillingBabaRotateConfirmDialog({
  open,
  busy,
  onCancel,
  onConfirm,
}: BillingBabaRotateConfirmDialogProps) {
  if (!open) return null;
  return (
    <div className="modal-backdrop" role="presentation">
      <div
        className="modal-card"
        role="dialog"
        aria-modal
        aria-labelledby="bb-rotate-title"
      >
        <h3 id="bb-rotate-title">Rotate partner credentials?</h3>
        <p className="muted" style={{ lineHeight: 1.5, marginTop: 8 }}>
          This updates <strong>only Nazdikwala&apos;s inbound verification</strong> for
          Billing Baba traffic. Billing Baba must be given the new secret separately
          (or rotate on the Billing Baba side). Otherwise Billing Baba → Nazdikwala
          webhooks may be rejected after the 24-hour grace window.
        </p>
        <p className="muted" style={{ lineHeight: 1.5, marginTop: 8 }}>
          Outbound calls from Nazdikwala to Billing Baba keep using the existing
          outbound secret until coordinated on both sides.
        </p>
        <div className="actions-row" style={{ marginTop: 20 }}>
          <button className="secondary-button" disabled={busy} onClick={onCancel} type="button">
            Cancel
          </button>
          <button className="primary-button" disabled={busy} onClick={onConfirm} type="button">
            {busy ? "Rotating…" : "Rotate credentials"}
          </button>
        </div>
      </div>
    </div>
  );
}

type BillingBabaRotateRevealDialogProps = {
  open: boolean;
  graceExpiresAt: string;
  partnerSecret?: string;
  onClose: () => void;
};

export function BillingBabaRotateRevealDialog({
  open,
  graceExpiresAt,
  partnerSecret,
  onClose,
}: BillingBabaRotateRevealDialogProps) {
  const [copied, setCopied] = useState(false);

  useEffect(() => {
    if (!open) {
      setCopied(false);
    }
  }, [open]);

  if (!open) return null;

  const graceLabel = (() => {
    const dt = new Date(graceExpiresAt);
    return Number.isNaN(dt.getTime()) ? graceExpiresAt : dt.toLocaleString();
  })();

  return (
    <div className="modal-backdrop" role="presentation">
      <div
        className="modal-card"
        role="dialog"
        aria-modal
        aria-labelledby="bb-rotate-reveal-title"
      >
        <h3 id="bb-rotate-reveal-title">Credentials rotated</h3>
        <p className="muted" style={{ lineHeight: 1.5, marginTop: 8 }}>
          Grace window ends: <strong>{graceLabel}</strong>. Until then, Nazdikwala
          accepts both the previous and new inbound secrets.
        </p>
        <p className="muted" style={{ lineHeight: 1.5, marginTop: 8 }}>
          Share the new secret with Billing Baba operators if they must sign inbound
          traffic to Nazdikwala. This screen will not show the secret again.
        </p>
        {partnerSecret ? (
          <div style={{ marginTop: 16 }}>
            <p className="muted" style={{ fontSize: "0.85rem", marginBottom: 6 }}>
              One-time partner secret
            </p>
            <code className="integration-secret-reveal">{partnerSecret}</code>
            <button
              className="secondary-button"
              style={{ marginTop: 10 }}
              type="button"
              onClick={() => {
                void navigator.clipboard.writeText(partnerSecret).then(() => {
                  setCopied(true);
                });
              }}
            >
              {copied ? "Copied" : "Copy secret"}
            </button>
          </div>
        ) : (
          <p className="muted" style={{ marginTop: 12 }}>
            Secret was already shown for this request. Check your prior copy or rotate
            again with a new idempotency key if needed.
          </p>
        )}
        <div className="actions-row" style={{ marginTop: 20 }}>
          <button className="primary-button" onClick={onClose} type="button">
            Done
          </button>
        </div>
      </div>
    </div>
  );
}