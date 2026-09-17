"use client";

import { useEffect, useState } from "react";
import { useParams } from "next/navigation";

import { fetchOrder } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  ErrorState,
  formatCurrency,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

export default function OrderDetailPage() {
  const params = useParams<{ orderId: string }>();
  const orderId = params.orderId;
  const [data, setData] = useState<Record<string, unknown> | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchOrder(orderId);
        if (!active) return;
        setData(result as Record<string, unknown>);
      } catch (err) {
        if (!active) return;
        setError(getApiErrorMessage(err));
      } finally {
        if (active) setLoading(false);
      }
    })();
    return () => {
      active = false;
    };
  }, [orderId]);

  const order = data?.order as Record<string, unknown> | undefined;
  const items = (data?.items as Array<Record<string, unknown>>) ?? [];
  const timeline = (data?.timeline as Array<Record<string, unknown>>) ?? [];
  const payments = (data?.payments as Array<Record<string, unknown>>) ?? [];

  return (
    <>
      <PageHeader
        title={(order?.orderNumber as string) ?? "Order details"}
        description="Timeline, payment, delivery and line items."
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="detail" /> : null}

      {!loading && order ? (
        <Panel title="Summary">
          <dl className="detail-grid">
            <div className="detail-row">
              <dt>Order status</dt>
              <dd><StatusBadge value={order.orderStatus as string} /></dd>
            </div>
            <div className="detail-row">
              <dt>Payment status</dt>
              <dd><StatusBadge value={order.paymentStatus as string} /></dd>
            </div>
            <div className="detail-row">
              <dt>Payment mode</dt>
              <dd>{order.paymentMode as string}</dd>
            </div>
            <div className="detail-row">
              <dt>Fulfillment</dt>
              <dd>{order.fulfillmentType as string}</dd>
            </div>
            <div className="detail-row">
              <dt>Subtotal</dt>
              <dd>{formatCurrency(order.subtotal as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Platform fee</dt>
              <dd>{formatCurrency(order.platformFee as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Delivery fee</dt>
              <dd>{formatCurrency(order.deliveryFee as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Discount</dt>
              <dd>{formatCurrency(order.discountAmount as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Total</dt>
              <dd>{formatCurrency(order.totalAmount as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Coupon</dt>
              <dd>{(order.couponLabel as string) ?? "—"}</dd>
            </div>
            <div className="detail-row">
              <dt>Created</dt>
              <dd>{formatDate(order.createdAt as string)}</dd>
            </div>
          </dl>
        </Panel>
      ) : null}

      {!loading ? (
        <>
      <Panel title="Line items">
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Item</th>
                <th>Qty</th>
                <th>Unit price</th>
                <th>Line total</th>
              </tr>
            </thead>
            <tbody>
              {items.map((item) => (
                <tr key={item.id as string}>
                  <td>{item.productNameSnapshot as string}</td>
                  <td>{item.quantity as number}</td>
                  <td>{formatCurrency(item.unitPrice as string)}</td>
                  <td>{formatCurrency(item.lineTotal as string)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>

      <Panel title="Payments">
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Provider</th>
                <th>Mode</th>
                <th>Amount</th>
                <th>Status</th>
                <th>Captured</th>
              </tr>
            </thead>
            <tbody>
              {payments.map((payment) => (
                <tr key={payment.id as string}>
                  <td>{payment.provider as string}</td>
                  <td>{payment.paymentMode as string}</td>
                  <td>{formatCurrency(payment.amount as string)}</td>
                  <td><StatusBadge value={payment.status as string} /></td>
                  <td>{formatDate(payment.capturedAt as string)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>

      <Panel title="Timeline">
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>From</th>
                <th>To</th>
                <th>Reason</th>
                <th>When</th>
              </tr>
            </thead>
            <tbody>
              {timeline.map((entry) => (
                <tr key={entry.id as string}>
                  <td>{(entry.fromStatus as string) ?? "—"}</td>
                  <td>{entry.toStatus as string}</td>
                  <td>{(entry.reason as string) ?? "—"}</td>
                  <td>{formatDate(entry.createdAt as string)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>
        </>
      ) : null}
    </>
  );
}
