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
  fetchCustomListings,
  fetchDashboard,
  fetchPendingVendors,
  reviewCustomListing,
  verifyVendor,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import type {
  DashboardStats,
  VendorSummary,
} from "@/lib/types";

const PENDING_LISTINGS_HREF = "/admin/catalogue?tab=listings";

function formatRupees(mrpMinor: number) {
  return `₹${(mrpMinor / 100).toFixed(mrpMinor % 100 === 0 ? 0 : 2)}`;
}

export default function AdminDashboardPage() {
  const [dashboard, setDashboard] = useState<DashboardStats | null>(null);
  const [pendingVendors, setPendingVendors] = useState<VendorSummary[]>([]);
  const [pendingListings, setPendingListings] = useState<
    Array<Record<string, unknown>>
  >([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [busyRequestId, setBusyRequestId] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const [stats, pending, listings] = await Promise.all([
        fetchDashboard(),
        fetchPendingVendors(),
        fetchCustomListings({ kind: "product", limit: 25, offset: 0 }),
      ]);
      setDashboard(stats);
      setPendingVendors(pending.data ?? []);
      setPendingListings(listings.data ?? []);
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
    listingId: string,
    action: "clear" | "add_to_master",
  ) {
    setBusyRequestId(listingId);
    setError(null);
    try {
      await reviewCustomListing(listingId, action, "product");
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
            href={PENDING_LISTINGS_HREF}
            label="Custom listings"
            value={pendingListings.length}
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
            <Link className="detail-link" href={PENDING_LISTINGS_HREF}>
              View all
            </Link>
          }
          title="Custom listings to review"
        >
          {pendingListings.length === 0 ? (
            <EmptyState label="No custom listings waiting for review." />
          ) : (
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Photo</th>
                    <th>Item</th>
                    <th>Price</th>
                    <th>Created</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {pendingListings.map((listing) => {
                    const id = listing.id as string;
                    const imageUrl = resolveMediaUrl(
                      listing.imageUrl as string | null,
                    );
                    const priceMinor = Number(
                      listing.priceMinor ?? listing.mrpMinor ?? 0,
                    );
                    return (
                    <tr key={id}>
                      <td>
                        {imageUrl ? (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img
                            alt=""
                            src={imageUrl}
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
                        <strong>{listing.name as string}</strong>
                      </td>
                      <td>{formatRupees(priceMinor)}</td>
                      <td>{formatDate(listing.createdAt as string)}</td>
                      <td className="actions-cell">
                        <button
                          className="secondary-button small"
                          disabled={busyRequestId === id}
                          onClick={() => void handleReview(id, "clear")}
                          type="button"
                        >
                          Mark reviewed
                        </button>
                        <button
                          className="primary-button small"
                          disabled={busyRequestId === id}
                          onClick={() => void handleReview(id, "add_to_master")}
                          type="button"
                        >
                          Add to master
                        </button>
                      </td>
                    </tr>
                    );
                  })}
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
