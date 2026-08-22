'use client';

import { useMemo, useState } from 'react';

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

type VendorOrderPaymentView = {
  id: string;
  orderNumber: string;
  vendorId: string;
  paymentStatus: string;
  totalAmountMinor: number;
  paymentConfirmation: PaymentConfirmation | null;
};

/**
 * Vendor-facing payment-claimed panel.
 * Renders screenshot from GET /v1/vendors/:vendorId/orders/:orderId
 * (`paymentConfirmation.screenshot`) so the shop can verify UPI credit.
 */
export function PaymentClaimedPanel({
  order,
  apiBaseUrl,
  accessToken,
  onConfirmed,
  onDenied,
}: {
  order: VendorOrderPaymentView;
  apiBaseUrl: string;
  accessToken: string;
  onConfirmed?: () => void;
  onDenied?: () => void;
}) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const amountLabel = useMemo(() => {
    return `₹${(order.totalAmountMinor / 100).toFixed(2)}`;
  }, [order.totalAmountMinor]);

  const screenshotUrl = order.paymentConfirmation?.screenshot?.url
    ? `${apiBaseUrl}${order.paymentConfirmation.screenshot.url}?vendorId=${order.vendorId}`
    : null;

  async function confirmReceived() {
    setBusy(true);
    setError(null);
    try {
      const response = await fetch(
        `${apiBaseUrl}/v1/orders/${order.id}/payment-confirmations`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            role: 'vendor',
            vendorId: order.vendorId,
            outcome: 'received',
          }),
        },
      );
      if (!response.ok) {
        const body = (await response.json().catch(() => null)) as {
          message?: string;
        } | null;
        throw new Error(body?.message ?? 'Could not confirm payment');
      }
      onConfirmed?.();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Request failed');
    } finally {
      setBusy(false);
    }
  }

  async function denyPayment() {
    setBusy(true);
    setError(null);
    try {
      const response = await fetch(
        `${apiBaseUrl}/v1/orders/${order.id}/payment-confirmations`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            role: 'vendor',
            vendorId: order.vendorId,
            outcome: 'denied',
          }),
        },
      );
      if (!response.ok) {
        const body = (await response.json().catch(() => null)) as {
          message?: string;
        } | null;
        throw new Error(body?.message ?? 'Could not deny payment');
      }
      onDenied?.();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Request failed');
    } finally {
      setBusy(false);
    }
  }

  return (
    <section
      style={{
        border: '1px solid #e5e7eb',
        borderRadius: 12,
        padding: 16,
        maxWidth: 480,
        background: '#fff',
      }}
    >
      <h2 style={{ margin: '0 0 8px', fontSize: 18 }}>Payment claimed</h2>
      <p style={{ margin: '0 0 12px', color: '#4b5563' }}>
        Order <strong>{order.orderNumber}</strong> • {amountLabel}
      </p>
      <p style={{ margin: '0 0 12px', color: '#6b7280', fontSize: 14 }}>
        Status: {order.paymentStatus}
      </p>

      {screenshotUrl ? (
        <div style={{ marginBottom: 16 }}>
          <p style={{ margin: '0 0 8px', fontWeight: 600 }}>Customer screenshot</p>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={screenshotUrl}
            alt="Customer payment screenshot"
            style={{
              width: '100%',
              maxHeight: 360,
              objectFit: 'contain',
              borderRadius: 8,
              border: '1px solid #e5e7eb',
              background: '#f9fafb',
            }}
          />
        </div>
      ) : (
        <p style={{ margin: '0 0 16px', color: '#9ca3af', fontSize: 14 }}>
          No screenshot attached. Verify the UPI credit in your bank/UPI app.
        </p>
      )}

      {error ? (
        <p style={{ color: '#b91c1c', marginBottom: 12 }}>{error}</p>
      ) : null}

      <div style={{ display: 'flex', gap: 8 }}>
        <button
          type="button"
          disabled={busy}
          onClick={confirmReceived}
          style={{
            flex: 1,
            padding: '10px 12px',
            borderRadius: 8,
            border: 0,
            background: '#0f766e',
            color: '#fff',
            fontWeight: 700,
            cursor: 'pointer',
          }}
        >
          Payment Received
        </button>
        <button
          type="button"
          disabled={busy}
          onClick={denyPayment}
          style={{
            flex: 1,
            padding: '10px 12px',
            borderRadius: 8,
            border: '1px solid #d1d5db',
            background: '#fff',
            fontWeight: 600,
            cursor: 'pointer',
          }}
        >
          Not received
        </button>
      </div>
    </section>
  );
}
