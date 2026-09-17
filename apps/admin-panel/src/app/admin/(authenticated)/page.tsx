"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import {
  EmptyState,
  ErrorState,
  formatCurrency,
  LoadingState,
  PageHeader,
  Panel,
  StatCard,
} from "@/components/admin/ui";
import { fetchDashboard, fetchPendingVendors, verifyVendor } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import type { DashboardStats, VendorSummary } from "@/lib/types";

export default function AdminDashboardPage() {
  const [dashboard, setDashboard] = useState<DashboardStats | null>(null);
  const [pendingVendors, setPendingVendors] = useState<VendorSummary[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const [stats, pending] = await Promise.all([
        fetchDashboard(),
        fetchPendingVendors(),
      ]);
      setDashboard(stats);
      setPendingVendors(pending.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, []);

  async function handleVerify(
    vendorId: string,
    status: "VERIFIED" | "REJECTED" | "SUSPENDED",
  ) {
    try {
      await verifyVendor(vendorId, status);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        description="Platform overview and pending actions."
        title="Dashboard"
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="dashboard" /> : null}

      {!loading && dashboard ? (
        <section className="stat-grid">
          <StatCard label="Users" value={dashboard.userCount} />
          <StatCard label="Vendors" value={dashboard.vendorCount} />
          <StatCard label="Orders" value={dashboard.orderCount} />
          <StatCard
            label="Revenue"
            value={formatCurrency(dashboard.totalRevenue)}
          />
          <StatCard
            label="Platform fees"
            value={formatCurrency(dashboard.platformFees)}
          />
          <StatCard label="Pending vendors" value={dashboard.pendingVendorCount} />
          <StatCard label="Pending reports" value={dashboard.pendingReportCount} />
          <StatCard label="Disputed orders" value={dashboard.disputedOrderCount} />
          <StatCard label="Active ads" value={dashboard.activeAdCampaignCount} />
          <StatCard
            label="Delivery partners"
            value={dashboard.deliveryPartnerCount}
          />
          <StatCard label="Active coupons" value={dashboard.activeCouponCount} />
        </section>
      ) : null}

      {!loading ? (
        <Panel title="Pending vendor verification">
          {pendingVendors.length === 0 ? (
            <EmptyState label="No pending vendors." />
          ) : (
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Shop</th>
                    <th>Phone</th>
                    <th>Locality</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {pendingVendors.map((vendor) => (
                    <tr key={vendor.id}>
                      <td>
                        <Link className="detail-link" href={`/admin/vendors/${vendor.id}`}>
                          {vendor.name}
                        </Link>
                      </td>
                      <td>{vendor.phone ?? "—"}</td>
                      <td>{vendor.locality ?? "—"}</td>
                      <td className="actions-cell">
                        <button
                          className="primary-button small"
                          onClick={() => void handleVerify(vendor.id, "VERIFIED")}
                          type="button"
                        >
                          Verify
                        </button>
                        <button
                          className="secondary-button small"
                          onClick={() => void handleVerify(vendor.id, "REJECTED")}
                          type="button"
                        >
                          Reject
                        </button>
                        <button
                          className="secondary-button small"
                          onClick={() => void handleVerify(vendor.id, "SUSPENDED")}
                          type="button"
                        >
                          Suspend
                        </button>
                      </td>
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
