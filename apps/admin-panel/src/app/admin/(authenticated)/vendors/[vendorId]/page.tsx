"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useParams } from "next/navigation";

import {
  fetchVendor,
  fetchVendorOrders,
  fetchVendorProducts,
  updateVendorOperationalStatus,
  verifyVendor,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import type { OrderSummary } from "@/lib/types";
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

export default function VendorDetailPage() {
  const params = useParams<{ vendorId: string }>();
  const vendorId = params.vendorId;
  const [detail, setDetail] = useState<Record<string, unknown> | null>(null);
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [orders, setOrders] = useState<OrderSummary[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const [vendorData, productData, orderData] = await Promise.all([
        fetchVendor(vendorId),
        fetchVendorProducts(vendorId),
        fetchVendorOrders(vendorId),
      ]);
      setDetail(vendorData as Record<string, unknown>);
      setProducts(productData.data);
      setOrders(orderData.data);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, [vendorId]);

  const vendor = detail?.vendor as Record<string, unknown> | undefined;

  async function handleOperationalStatus(
    operationalStatus: "OPEN" | "CLOSED",
  ) {
    try {
      await updateVendorOperationalStatus(vendorId, operationalStatus);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  async function handleVerify(status: "VERIFIED" | "REJECTED" | "SUSPENDED") {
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
        title={(vendor?.name as string) ?? "Vendor"}
        description="Profile, catalogue, orders and payments."
        action={
          <div className="actions-row">
            <button
              className="primary-button small"
              onClick={() => void handleVerify("VERIFIED")}
              type="button"
            >
              Verify
            </button>
            <button
              className="secondary-button small"
              onClick={() => void handleVerify("REJECTED")}
              type="button"
            >
              Reject
            </button>
            <button
              className="secondary-button small"
              onClick={() => void handleVerify("SUSPENDED")}
              type="button"
            >
              Suspend
            </button>
            <button
              className="secondary-button small"
              onClick={() => void handleOperationalStatus("CLOSED")}
              type="button"
            >
              Close shop
            </button>
            <button
              className="secondary-button small"
              onClick={() => void handleOperationalStatus("OPEN")}
              type="button"
            >
              Open shop
            </button>
            {vendor?.ownerUserId ? (
              <Link
                className="secondary-button small"
                href={`/admin/users/${vendor.ownerUserId as string}`}
              >
                Block vendor account
              </Link>
            ) : null}
          </div>
        }
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="detail" /> : null}

      {!loading && vendor ? (
        <Panel title="Profile">
          <dl className="detail-grid">
            <div className="detail-row">
              <dt>Nazdikwala ID</dt>
              <dd>{vendor.uniqueNazdikwalaId as string}</dd>
            </div>
            <div className="detail-row">
              <dt>Phone</dt>
              <dd>{vendor.phone as string}</dd>
            </div>
            <div className="detail-row">
              <dt>Verification</dt>
              <dd><StatusBadge value={vendor.verificationStatus as string} /></dd>
            </div>
            <div className="detail-row">
              <dt>Operational</dt>
              <dd><StatusBadge value={vendor.operationalStatus as string} /></dd>
            </div>
            <div className="detail-row">
              <dt>Locality</dt>
              <dd>{(vendor.locality as string) ?? "—"}</dd>
            </div>
            <div className="detail-row">
              <dt>Orders</dt>
              <dd>{detail?.orderCount as number}</dd>
            </div>
            <div className="detail-row">
              <dt>Products</dt>
              <dd>{detail?.productCount as number}</dd>
            </div>
          </dl>
        </Panel>
      ) : null}

      {!loading ? (
        <Panel title="Catalogue">
        {products.length === 0 ? (
          <EmptyState label="No products listed." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Product</th>
                  <th>Price</th>
                  <th>Available</th>
                </tr>
              </thead>
              <tbody>
                {products.map((product) => (
                  <tr key={product.id as string}>
                    <td>{product.name as string}</td>
                    <td>{formatCurrency(product.price as string)}</td>
                    <td>{product.isAvailable ? "Yes" : "No"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
      ) : null}

      {!loading ? (
      <Panel title="Recent orders">
        {orders.length === 0 ? (
          <EmptyState label="No orders yet." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Status</th>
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
