"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";

import {
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import type { VendorDetail } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatCurrency, formatDate, useResource } from "@/lib/hooks";

export default function VendorDetailPage() {
  const { api } = useAuth();
  const params = useParams<{ id: string }>();
  const [notes, setNotes] = useState("");
  const loader = useCallback(
    () => api.getVendor(params.id),
    [api, params.id],
  );
  const { data: vendor, loading, error, reload } = useResource<VendorDetail>(
    loader,
    [loader],
  );

  async function verify(status: "VERIFIED" | "REJECTED" | "SUSPENDED") {
    await api.updateVendorVerification(params.id, status, notes || undefined);
    await reload();
  }

  if (loading) return <LoadingBlock />;
  if (error) return <ErrorBlock message={error} />;
  if (!vendor) return <ErrorBlock message="Vendor not found" />;

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title={vendor.name}
        description={vendor.uniqueNazdikwalaId}
        actions={<Link href="/vendors">Back to vendors</Link>}
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.detailGrid}>
          <div className={uiStyles.detailItem}>
            <label>Verification</label>
            <StatusBadge status={vendor.verificationStatus} />
          </div>
          <div className={uiStyles.detailItem}>
            <label>Operational status</label>
            <strong>{vendor.operationalStatus}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Phone</label>
            <strong>{vendor.phone ?? "—"}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Locality</label>
            <strong>{vendor.locality ?? "—"}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Rating</label>
            <strong>{vendor.ratingAverage}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Completed orders</label>
            <strong>{vendor.completedOrdersCount}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Products</label>
            <strong>{vendor.productCount}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>Payment flow</label>
            <strong>{vendor.paymentProfile?.paymentFlow ?? "—"}</strong>
          </div>
          <div className={uiStyles.detailItem}>
            <label>UPI ID</label>
            <strong>{vendor.paymentProfile?.upiId ?? "—"}</strong>
          </div>
        </div>
        {vendor.description ? (
          <p style={{ padding: "0 16px 16px", color: "#475569" }}>
            {vendor.description}
          </p>
        ) : null}
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Verification actions</strong>
        </div>
        <div className={uiStyles.formGrid}>
          <label>
            Admin notes
            <textarea
              className={uiStyles.input}
              rows={3}
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
            />
          </label>
        </div>
        <div className={uiStyles.formActions}>
          <button type="button" className={uiStyles.btnPrimary} onClick={() => void verify("VERIFIED")}>
            Verify
          </button>
          <button type="button" className={uiStyles.btnGhost} onClick={() => void verify("REJECTED")}>
            Reject
          </button>
          <button type="button" className={uiStyles.btnDanger} onClick={() => void verify("SUSPENDED")}>
            Suspend
          </button>
        </div>
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Recent orders</strong>
        </div>
        {vendor.recentOrders.length === 0 ? (
          <div className={uiStyles.empty}>No orders yet.</div>
        ) : (
          <div className={uiStyles.tableWrap}>
            <table className={uiStyles.table}>
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Status</th>
                  <th>Total</th>
                  <th>Created</th>
                </tr>
              </thead>
              <tbody>
                {vendor.recentOrders.map((order) => (
                  <tr key={order.id}>
                    <td>
                      <Link href={`/orders/${order.id}`}>{order.orderNumber}</Link>
                    </td>
                    <td>
                      <StatusBadge status={order.orderStatus} />
                    </td>
                    <td>{formatCurrency(order.total)}</td>
                    <td>{formatDate(order.createdAt)}</td>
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
