"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import {
  EmptyState,
  ErrorState,
  formatCurrency,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
  StatCard,
} from "@/components/admin/ui";
import {
  fetchDashboard,
  fetchMasterProductRequests,
  fetchPendingVendors,
  reviewMasterProductRequest,
  verifyVendor,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import type {
  DashboardStats,
  MasterProductRequest,
  VendorSummary,
} from "@/lib/types";

const PENDING_REQUESTS_HREF = "/admin/catalogue?tab=requests";

function formatRupees(mrpMinor: number) {
  return `₹${(mrpMinor / 100).toFixed(mrpMinor % 100 === 0 ? 0 : 2)}`;
}

export default function AdminDashboardPage() {
  const [dashboard, setDashboard] = useState<DashboardStats | null>(null);
  const [pendingVendors, setPendingVendors] = useState<VendorSummary[]>([]);
  const [pendingRequests, setPendingRequests] = useState<MasterProductRequest[]>(
    [],
  );
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [busyRequestId, setBusyRequestId] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const [stats, pending, requests] = await Promise.all([
        fetchDashboard(),
        fetchPendingVendors(),
        fetchMasterProductRequests({ status: "PENDING", limit: 25, offset: 0 }),
      ]);
      setDashboard(stats);
      setPendingVendors(pending.data ?? []);
      setPendingRequests(requests.data ?? []);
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

  async function handleReview(
    requestId: string,
    status: "APPROVED" | "REJECTED",
  ) {
    setBusyRequestId(requestId);
    setError(null);
    try {
      await reviewMasterProductRequest(requestId, status);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyRequestId(null);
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
          <StatCard
            href={PENDING_REQUESTS_HREF}
            label="Addition requests"
            value={dashboard.pendingProductRequestCount ?? pendingRequests.length}
          />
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
        <Panel
          action={
            <Link className="detail-link" href={PENDING_REQUESTS_HREF}>
              View all
            </Link>
          }
          title="Pending product addition requests"
        >
          {pendingRequests.length === 0 ? (
            <EmptyState label="No pending addition requests." />
          ) : (
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Photo</th>
                    <th>Product</th>
                    <th>MRP</th>
                    <th>Requested</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {pendingRequests.map((request) => (
                    <tr key={request.id}>
                      <td>
                        {resolveMediaUrl(request.imageUrl) ? (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img
                            alt=""
                            src={resolveMediaUrl(request.imageUrl)!}
                            style={{
                              width: 40,
                              height: 40,
                              objectFit: "cover",
                              borderRadius: 8,
                            }}
                          />
                        ) : (
                          "—"
                        )}
                      </td>
                      <td>
                        <strong>{request.name}</strong>
                        <p className="muted small">{request.description}</p>
                      </td>
                      <td>{formatRupees(request.mrpMinor)}</td>
                      <td>{formatDate(request.createdAt)}</td>
                      <td className="actions-cell">
                        <button
                          className="primary-button small"
                          disabled={busyRequestId === request.id}
                          onClick={() => void handleReview(request.id, "APPROVED")}
                          type="button"
                        >
                          Approve
                        </button>
                        <button
                          className="secondary-button small"
                          disabled={busyRequestId === request.id}
                          onClick={() => void handleReview(request.id, "REJECTED")}
                          type="button"
                        >
                          Deny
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
