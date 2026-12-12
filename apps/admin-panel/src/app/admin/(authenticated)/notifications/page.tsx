"use client";

import { useEffect, useState } from "react";

import { broadcastNotification, fetchNotifications } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  EmptyState,
  ErrorState,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
} from "@/components/admin/ui";

export default function NotificationsPage() {
  const [notifications, setNotifications] = useState<
    Array<Record<string, unknown>>
  >([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [form, setForm] = useState({
    type: "SYSTEM" as "SYSTEM" | "PROMOTION",
    role: "CUSTOMER",
    title: "",
    body: "",
  });
  const [broadcastResult, setBroadcastResult] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchNotifications(50);
      setNotifications(result.data);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, []);

  async function handleBroadcast() {
    setBroadcastResult(null);
    try {
      const result = await broadcastNotification({
        type: form.type,
        role: form.role,
        title: form.title,
        body: form.body,
      });
      setBroadcastResult(`Sent to ${result.sent} users via FCM.`);
      setForm({ ...form, title: "", body: "" });
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        description="FCM broadcast and recent notification log."
        title="Notifications"
      />

      <Panel title="Broadcast (FCM)">
        <div className="filters-row">
          <select
            value={form.role}
            onChange={(e) => setForm({ ...form, role: e.target.value })}
          >
            <option value="CUSTOMER">Customers</option>
            <option value="VENDOR">Vendors</option>
            <option value="DELIVERY_PARTNER">Delivery partners</option>
          </select>
          <select
            value={form.type}
            onChange={(e) =>
              setForm({ ...form, type: e.target.value as "SYSTEM" | "PROMOTION" })
            }
          >
            <option value="SYSTEM">Announcement</option>
            <option value="PROMOTION">Offer or deal</option>
          </select>
          <input
            placeholder="Title"
            value={form.title}
            onChange={(e) => setForm({ ...form, title: e.target.value })}
          />
          <input
            placeholder="Message body"
            value={form.body}
            onChange={(e) => setForm({ ...form, body: e.target.value })}
          />
          <button
            className="primary-button"
            disabled={!form.title.trim() || !form.body.trim()}
            onClick={() => void handleBroadcast()}
            type="button"
          >
            Send broadcast
          </button>
        </div>
        {broadcastResult ? <p className="muted small">{broadcastResult}</p> : null}
      </Panel>

      <Panel title="Recent notifications">
        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && notifications.length === 0 ? <EmptyState /> : null}

        {!loading && notifications.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Type</th>
                  <th>Title</th>
                  <th>Body</th>
                  <th>User</th>
                  <th>Created</th>
                </tr>
              </thead>
              <tbody>
                {notifications.map((notification) => (
                  <tr key={notification.id as string}>
                    <td>{notification.type as string}</td>
                    <td>{notification.title as string}</td>
                    <td>{notification.body as string}</td>
                    <td>{notification.userId as string}</td>
                    <td>{formatDate(notification.createdAt as string)}</td>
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
