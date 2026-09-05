"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import { fetchDisputedOrders, resolveDispute } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import type { OrderSummary } from "@/lib/types";
import {
  EmptyState,
  ErrorState,
  formatCurrency,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

export default function DisputesPage() {
  const [orders, setOrders] = useState<OrderSummary[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchDisputedOrders();
      setOrders(result.data);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, []);

  async function handleResolve(
    orderId: string,
    resolution: "confirm_payment" | "cancel_order",
  ) {
    const confirmed = window.confirm(
      resolution === "confirm_payment"
        ? "Confirm vendor payment for this order?"
        : "Cancel this disputed order?",
    );
    if (!confirmed) return;
    try {
      await resolveDispute(orderId, resolution);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        description="Resolve direct UPI payment disputes per PRD rules."
        title="Disputes"
      />
      <Panel>
        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && orders.length === 0 ? (
          <EmptyState label="No disputed orders." />
        ) : null}

        {!loading && orders.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Order status</th>
                  <th>Payment status</th>
                  <th>Total</th>
                  <th>Deadline</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {orders.map((order) => (
                  <tr key={order.id}>
                    <td>
                      <Link className="detail-link" href={`/admin/orders/${order.id}`}>
                        {order.orderNumber}
                      </Link>
                    </td>
                    <td><StatusBadge value={order.orderStatus} /></td>
                    <td><StatusBadge value={order.paymentStatus} /></td>
                    <td>{formatCurrency(order.totalAmount)}</td>
                    <td>{formatDate(order.disputeDeadlineAt)}</td>
                    <td className="actions-cell">
                      <button
                        className="primary-button small"
                        onClick={() => void handleResolve(order.id, "confirm_payment")}
                        type="button"
                      >
                        Confirm payment
                      </button>
                      <button
                        className="secondary-button small"
                        onClick={() => void handleResolve(order.id, "cancel_order")}
                        type="button"
                      >
                        Cancel order
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </Panel>
    </>
  );
}
