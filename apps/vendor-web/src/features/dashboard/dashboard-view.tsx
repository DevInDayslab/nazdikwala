"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";

import {
  asArray,
  asRecord,
  asString,
  ErrorState,
  formatMinor,
  LoadingState,
  PageHeader,
  Panel,
  StatCard,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { subscribeSse } from "@/lib/sse";
import { fetchDashboard, updateVendorStatus } from "@/lib/vendor-api";

function metric(dashboard: Record<string, unknown> | null, keys: string[]) {
  const metrics = asRecord(dashboard?.metrics);
  for (const key of keys) {
    if (dashboard?.[key] != null) return dashboard[key];
    if (metrics?.[key] != null) return metrics[key];
  }
  return 0;
}

export function DashboardView() {
  const { vendor, refreshVendor } = useAuth();
  const [dashboard, setDashboard] = useState<Record<string, unknown> | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    setError(null);
    try {
      setDashboard(await fetchDashboard());
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  useEffect(() => {
    return subscribeSse("/vendors/me/events", () => {
      void load();
    });
  }, [load]);

  async function setStatus(operationalStatus: string) {
    try {
      await updateVendorStatus(operationalStatus);
      await refreshVendor();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  if (loading) return <LoadingState />;

  const recent = asArray(
    dashboard?.recentOrders ?? asRecord(dashboard?.metrics)?.recentOrders,
  );
  const salesMinor = Number(
    metric(dashboard, ["todaysSalesMinor", "todaySalesMinor"]) ?? 0,
  );

  return (
    <>
      <PageHeader
        title="Overview"
        description={`${vendor?.name ?? "Shop"} · ${vendor?.operationalStatus ?? (vendor?.isOpen ? "OPEN" : "CLOSED")}`}
        action={
          <div className="actions-row">
            {["OPEN", "BUSY", "CLOSED"].map((status) => (
              <button
                className={
                  vendor?.operationalStatus === status
                    ? "primary-button small"
                    : "secondary-button small"
                }
                key={status}
                onClick={() => void setStatus(status)}
                type="button"
              >
                {status}
              </button>
            ))}
          </div>
        }
      />
      {error ? <ErrorState message={error} /> : null}
      <section className="stat-grid">
        <StatCard
          href="/orders"
          label="Pending requests"
          value={Number(metric(dashboard, ["pendingRequestCount", "pendingCount"]))}
        />
        <StatCard
          label="Today's sales"
          value={
            typeof dashboard?.todaysSales === "string"
              ? dashboard.todaysSales
              : formatMinor(salesMinor)
          }
        />
        <StatCard
          href="/orders"
          label="Orders today"
          value={Number(metric(dashboard, ["ordersToday", "ordersCount"]))}
        />
        <StatCard
          href="/growth"
          label="Ad spend"
          value={
            typeof dashboard?.adSpend === "string"
              ? dashboard.adSpend
              : formatMinor(Number(metric(dashboard, ["adSpendMinor"])))
          }
        />
      </section>
      <Panel title="Recent orders">
        {recent.length === 0 ? (
          <p className="muted">No recent orders.</p>
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Customer</th>
                  <th>Status</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {recent.map((entry) => {
                  const row = asRecord(entry);
                  if (!row) return null;
                  const id = asString(row.id || row.orderId);
                  return (
                    <tr key={id}>
                      <td>{asString(row.orderNumber, "—")}</td>
                      <td>{asString(row.customerName, "Customer")}</td>
                      <td>
                        <StatusBadge
                          value={asString(row.status || row.orderStatus, "PENDING")}
                        />
                      </td>
                      <td>
                        <Link className="detail-link" href={`/orders/${id}`}>
                          Open
                        </Link>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}
