"use client";

import { useEffect, useState } from "react";

import { fetchAnalytics } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  ErrorState,
  formatCurrency,
  LoadingState,
  PageHeader,
  Panel,
  StatCard,
} from "@/components/admin/ui";

export default function AnalyticsPage() {
  const [data, setData] = useState<Record<string, unknown> | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchAnalytics();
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
  }, []);

  const metrics = data?.metrics as Record<string, unknown> | undefined;

  return (
    <>
      <PageHeader
        description="Orders, revenue, users and vendor breakdowns."
        title="Analytics"
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="dashboard" /> : null}

      {!loading && metrics ? (
        <section className="stat-grid">
          <StatCard label="Users" value={metrics.userCount as number} />
          <StatCard label="Vendors" value={metrics.vendorCount as number} />
          <StatCard label="Orders" value={metrics.orderCount as number} />
          <StatCard
            label="Revenue"
            value={formatCurrency(metrics.totalRevenue as string)}
          />
          <StatCard
            label="Platform fees"
            value={formatCurrency(metrics.platformFees as string)}
          />
          <StatCard
            label="Delivery fees"
            value={formatCurrency(metrics.deliveryFees as string)}
          />
        </section>
      ) : null}

      {!loading && data ? (
        <>
          <Panel title="Orders by status">
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Status</th>
                    <th>Count</th>
                  </tr>
                </thead>
                <tbody>
                  {(
                    data.ordersByStatus as Array<{
                      status: string;
                      count: number;
                    }>
                  ).map((row) => (
                    <tr key={row.status}>
                      <td>{row.status}</td>
                      <td>{row.count}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Panel>

          <Panel title="Orders by payment mode">
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Mode</th>
                    <th>Count</th>
                  </tr>
                </thead>
                <tbody>
                  {(
                    data.ordersByPaymentMode as Array<{
                      mode: string;
                      count: number;
                    }>
                  ).map((row) => (
                    <tr key={row.mode}>
                      <td>{row.mode}</td>
                      <td>{row.count}</td>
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
