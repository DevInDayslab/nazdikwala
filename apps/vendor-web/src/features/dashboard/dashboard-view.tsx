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
import {
  isWithinVendorScheduledHours,
  resolveShopOperationalStatus,
} from "@/lib/vendor-home";

const SHOP_STATUSES = ["OPEN", "BUSY", "CLOSED"] as const;

function metric(dashboard: Record<string, unknown> | null, keys: string[]) {
  const metrics = asRecord(dashboard?.metrics);
  for (const key of keys) {
    if (dashboard?.[key] != null) return dashboard[key];
    if (metrics?.[key] != null) return metrics[key];
  }
  return 0;
}

export function DashboardView() {
  const { vendor, setVendorProfile } = useAuth();
  const [dashboard, setDashboard] = useState<Record<string, unknown> | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [statusError, setStatusError] = useState<string | null>(null);
  const [statusSaving, setStatusSaving] = useState(false);
  const [loading, setLoading] = useState(true);
  const activeOperationalStatus = resolveShopOperationalStatus(vendor);

  const load = useCallback(async (options?: { silent?: boolean }) => {
    if (!options?.silent) {
      setError(null);
    }
    try {
      setDashboard(await fetchDashboard());
      if (!options?.silent) {
        setError(null);
      }
    } catch (err) {
      if (!options?.silent) {
        setError(getApiErrorMessage(err));
      }
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  useEffect(() => {
    return subscribeSse("/vendors/me/events", () => {
      void load({ silent: true });
    });
  }, [load]);

  async function setStatus(operationalStatus: string) {
    if (statusSaving || operationalStatus === activeOperationalStatus) {
      return;
    }
    const goingLive =
      operationalStatus === "OPEN" || operationalStatus === "BUSY";
    if (
      goingLive &&
      !isWithinVendorScheduledHours(vendor?.operatingHours)
    ) {
      const ok = window.confirm(
        "You are outside your usual working hours. Customers will still see your shop as live. Continue?",
      );
      if (!ok) return;
    }
    setStatusError(null);
    setStatusSaving(true);
    const previousProfile = vendor;
    if (vendor) {
      setVendorProfile({ ...vendor, operationalStatus });
    }

    try {
      const updated = await updateVendorStatus(operationalStatus);
      setVendorProfile(updated);
    } catch (err) {
      setVendorProfile(previousProfile);
      setStatusError(getApiErrorMessage(err));
    } finally {
      setStatusSaving(false);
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
        description={`${vendor?.name ?? "Shop"} · ${activeOperationalStatus}`}
        action={
          <div className="actions-row">
            {SHOP_STATUSES.map((status) => (
              <button
                className={
                  activeOperationalStatus === status
                    ? "primary-button small"
                    : "secondary-button small"
                }
                disabled={statusSaving}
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
      {statusError ? (
        <ErrorState message={statusError} />
      ) : error ? (
        <ErrorState message={error} />
      ) : null}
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
