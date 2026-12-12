"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useParams } from "next/navigation";

import { fetchUser, updateUserStatus } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { adminUserDisplayName, type AdminUser, type OrderSummary } from "@/lib/types";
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

export default function UserDetailPage() {
  const params = useParams<{ userId: string }>();
  const userId = params.userId;
  const [user, setUser] = useState<AdminUser | null>(null);
  const [orders, setOrders] = useState<OrderSummary[]>([]);
  const [orderCount, setOrderCount] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const data = await fetchUser(userId);
      setUser(data.user);
      setOrders(data.recentOrders);
      setOrderCount(data.orderCount);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, [userId]);

  async function toggleStatus() {
    if (!user) return;
    if (
      user.isActive &&
      !window.confirm(
        "Block this account? The user will not be able to sign in with this phone number.",
      )
    ) {
      return;
    }
    try {
      await updateUserStatus(user.id, !user.isActive);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        title={user ? adminUserDisplayName(user) : "User details"}
        description="Profile, status and order history."
        action={
          user ? (
            <button
              className="secondary-button"
              onClick={() => void toggleStatus()}
              type="button"
            >
              {user.isActive ? "Block account" : "Unblock account"}
            </button>
          ) : null
        }
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="detail" /> : null}

      {!loading && user ? (
        <Panel title="Profile">
          <dl className="detail-grid">
            <div className="detail-row">
              <dt>Name</dt>
              <dd>{user.name ?? "—"}</dd>
            </div>
            {user.role === "VENDOR" ? (
              <div className="detail-row">
                <dt>Shop</dt>
                <dd>{user.shopName ?? "—"}</dd>
              </div>
            ) : null}
            <div className="detail-row">
              <dt>Phone</dt>
              <dd>{user.phone}</dd>
            </div>
            <div className="detail-row">
              <dt>Email</dt>
              <dd>{user.email ?? "—"}</dd>
            </div>
            <div className="detail-row">
              <dt>Role</dt>
              <dd>{user.role}</dd>
            </div>
            <div className="detail-row">
              <dt>Status</dt>
              <dd>
                <StatusBadge value={user.isActive ? "ACTIVE" : "BLOCKED"} />
              </dd>
            </div>
            <div className="detail-row">
              <dt>Premium</dt>
              <dd>{user.isPremium ? "Yes" : "No"}</dd>
            </div>
            <div className="detail-row">
              <dt>Orders</dt>
              <dd>{orderCount}</dd>
            </div>
            <div className="detail-row">
              <dt>Joined</dt>
              <dd>{formatDate(user.createdAt)}</dd>
            </div>
          </dl>
        </Panel>
      ) : null}

      {!loading ? (
        <Panel title="Recent orders">
        {orders.length === 0 ? (
          <EmptyState label="No orders for this user." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Status</th>
                  <th>Payment</th>
                  <th>Total</th>
                  <th>Date</th>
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
                    <td>{formatDate(order.createdAt)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
      ) : null}
    </>
  );
}
