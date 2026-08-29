"use client";

import Link from "next/link";
import { useEffect, useState } from "react";

import {
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatCard,
  StatusBadge,
} from "@/components/ui";
import { uiStyles } from "@/components/ui";
import type { DashboardStats } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatCurrency } from "@/lib/hooks";

export default function DashboardPage() {
  const { api, token } = useAuth();
  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [pendingVendors, setPendingVendors] = useState<
    Array<{ id: string; name: string; phone: string | null; locality: string | null }>
  >([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!token) {
      return;
    }

    async function load() {
      setLoading(true);
      setError(null);
      try {
        const [dashboard, vendors] = await Promise.all([
          api.getDashboard(),
          api.listPendingVendors(),
        ]);
        setStats(dashboard);
        setPendingVendors(vendors.data);
      } catch (loadError) {
        setError(
          loadError instanceof Error
            ? loadError.message
            : "Failed to load dashboard",
        );
      } finally {
        setLoading(false);
      }
    }
    void load();
  }, [api, token]);

  if (loading) return <LoadingBlock />;
  if (error) return <ErrorBlock message={error} />;
  if (!stats) return <ErrorBlock message="No dashboard data" />;

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Dashboard"
        description="Platform overview and pending operational work."
      />
      <div className={uiStyles.statsGrid}>
        <StatCard label="Users" value={stats.totalUsers} />
        <StatCard label="Vendors" value={stats.totalVendors} />
        <StatCard label="Delivery partners" value={stats.totalDeliveryPartners} />
        <StatCard label="Orders" value={stats.totalOrders} />
        <StatCard label="Orders (7d)" value={stats.ordersLast7Days} />
        <StatCard label="GMV" value={formatCurrency(stats.gmvTotal)} />
        <StatCard label="Pending vendors" value={stats.pendingVendorCount} />
        <StatCard label="Pending reports" value={stats.pendingReportCount} />
        <StatCard label="Payment disputes" value={stats.disputedPaymentCount} />
        <StatCard label="Active ad campaigns" value={stats.activeAdCampaignCount} />
        <StatCard
          label="Push notifications sent"
          value={stats.notificationSentCount ?? 0}
        />
      </div>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Pending vendor verification</strong>
          <Link href="/vendors?status=PENDING" className={uiStyles.linkBtn}>
            View all
          </Link>
        </div>
        {pendingVendors.length === 0 ? (
          <div className={uiStyles.empty}>No pending vendors.</div>
        ) : (
          <div className={uiStyles.tableWrap}>
            <table className={uiStyles.table}>
              <thead>
                <tr>
                  <th>Shop</th>
                  <th>Phone</th>
                  <th>Locality</th>
                  <th>Status</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {pendingVendors.map((vendor) => (
                  <tr key={vendor.id}>
                    <td>{vendor.name}</td>
                    <td>{vendor.phone ?? "—"}</td>
                    <td>{vendor.locality ?? "—"}</td>
                    <td>
                      <StatusBadge status="PENDING" />
                    </td>
                    <td>
                      <Link href={`/vendors/${vendor.id}`}>Review</Link>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}
