"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { useCallback } from "react";

import {
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import type { OrderDetail } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatCurrency, formatDate, useResource } from "@/lib/hooks";

export default function OrderDetailPage() {
  const { api } = useAuth();
  const params = useParams<{ id: string }>();
  const loader = useCallback(
    () => api.getOrder(params.id),
    [api, params.id],
  );
  const { data: order, loading, error, reload } = useResource<OrderDetail>(
    loader,
    [loader],
  );

  if (loading) return <LoadingBlock />;
  if (error) return <ErrorBlock message={error} />;
  if (!order) return <ErrorBlock message="Order not found" />;

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title={order.orderNumber}
        description={`${order.paymentMode} · ${order.fulfillmentType}`}
        actions={<Link href="/orders">Back to orders</Link>}
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.detailGrid}>
          <div className={uiStyles.detailItem}>
            <label>Order status</label>
            <StatusBadge status={order.orderStatus} />
          </div>
          <div className={uiStyles.detailItem}>
            <label>Payment status</label>
            <StatusBadge status={order.paymentStatus} />
          </div>
          <div className={uiStyles.detailItem}>
            <label>Total</label>
            <strong>{formatCurrency(order.total)}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Customer</label>
            <strong>{order.customer?.name ?? order.customer?.phone ?? "—"}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Vendor</label>
            <strong>{order.vendor?.name ?? "—"}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Created</label>
            <strong>{formatDate(order.createdAt)}</strong>
          </div>
        </div>
      </section>

      {order.paymentStatus === "DISPUTED" ? (
        <section className={uiStyles.panel}>
          <div className={uiStyles.panelHeader}>
            <strong>Dispute resolution</strong>
          </div>
          <div className={uiStyles.formActions}>
            <button
              type="button"
              className={uiStyles.btnPrimary}
              onClick={() =>
                void api
                  .resolveDispute(order.id, "confirm_payment")
                  .then(() => reload())
              }
            >
              Confirm payment
            </button>
            <button
              type="button"
              className={uiStyles.btnDanger}
              onClick={() =>
                void api.resolveDispute(order.id, "cancel_order").then(() => reload())
              }
            >
              Cancel order
            </button>
          </div>
        </section>
      ) : null}

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Items</strong>
        </div>
        <div className={uiStyles.tableWrap}>
          <table className={uiStyles.table}>
            <thead>
              <tr>
                <th>Product</th>
                <th>Qty</th>
                <th>Unit</th>
                <th>Line total</th>
              </tr>
            </thead>
            <tbody>
              {order.items.map((item) => (
                <tr key={item.id}>
                  <td>{item.productName}</td>
                  <td>{item.quantity}</td>
                  <td>{formatCurrency(item.unitPrice)}</td>
                  <td>{formatCurrency(item.lineTotal)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Timeline</strong>
        </div>
        <div className={uiStyles.tableWrap}>
          <table className={uiStyles.table}>
            <thead>
              <tr>
                <th>From</th>
                <th>To</th>
                <th>Reason</th>
                <th>At</th>
              </tr>
            </thead>
            <tbody>
              {order.statusHistory.map((entry, index) => (
                <tr key={`${entry.createdAt}-${index}`}>
                  <td>{entry.fromStatus ?? "—"}</td>
                  <td>{entry.toStatus}</td>
                  <td>{entry.reason ?? "—"}</td>
                  <td>{formatDate(entry.createdAt)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
