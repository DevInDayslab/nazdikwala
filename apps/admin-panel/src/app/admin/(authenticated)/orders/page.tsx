"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import { fetchOrders } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import type { OrderSummary } from "@/lib/types";
import {
  EmptyState,
  ErrorState,
  formatCurrency,
  formatDate,
  LoadingState,
  PageHeader,
  Pagination,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

const LIMIT = 25;

export default function OrdersPage() {
  const [orders, setOrders] = useState<OrderSummary[]>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [search, setSearch] = useState("");
  const [orderStatus, setOrderStatus] = useState("");
  const [paymentStatus, setPaymentStatus] = useState("");
  const [paymentMode, setPaymentMode] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchOrders({
          limit: LIMIT,
          offset,
          search: search || undefined,
          orderStatus: orderStatus || undefined,
          paymentStatus: paymentStatus || undefined,
          paymentMode: paymentMode || undefined,
        });
        if (!active) return;
        setOrders(result.data);
        setTotal(result.total);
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
  }, [offset, search, orderStatus, paymentStatus, paymentMode]);

  return (
    <>
      <PageHeader
        description="Filter orders by status, payment mode and disputes."
        title="Orders"
      />
      <Panel>
        <div className="filters-row">
          <input
            placeholder="Order number"
            value={search}
            onChange={(e) => {
              setOffset(0);
              setSearch(e.target.value);
            }}
          />
          <select
            value={orderStatus}
            onChange={(e) => {
              setOffset(0);
              setOrderStatus(e.target.value);
            }}
          >
            <option value="">All order status</option>
            <option value="PENDING_VENDOR_ACCEPTANCE">Pending acceptance</option>
            <option value="CONFIRMED">Confirmed</option>
            <option value="PACKING">Packing</option>
            <option value="OUT_FOR_DELIVERY">Out for delivery</option>
            <option value="DELIVERED">Delivered</option>
            <option value="COMPLETED">Completed</option>
            <option value="CANCELLED">Cancelled</option>
            <option value="DISPUTED">Disputed</option>
          </select>
          <select
            value={paymentStatus}
            onChange={(e) => {
              setOffset(0);
              setPaymentStatus(e.target.value);
            }}
          >
            <option value="">All payment status</option>
            <option value="PENDING">Pending</option>
            <option value="CAPTURED">Captured</option>
            <option value="DISPUTED">Disputed</option>
            <option value="REFUNDED">Refunded</option>
          </select>
          <select
            value={paymentMode}
            onChange={(e) => {
              setOffset(0);
              setPaymentMode(e.target.value);
            }}
          >
            <option value="">All payment modes</option>
            <option value="RAZORPAY">Razorpay</option>
            <option value="DIRECT_UPI">Direct UPI</option>
            <option value="COD">COD</option>
          </select>
        </div>

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && orders.length === 0 ? <EmptyState /> : null}

        {!loading && orders.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Order status</th>
                  <th>Payment</th>
                  <th>Mode</th>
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
                    <td><StatusBadge value={order.paymentStatus} /></td>
                    <td>{order.paymentMode}</td>
                    <td>{formatCurrency(order.totalAmount)}</td>
                    <td>{formatDate(order.createdAt)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        <Pagination
          limit={LIMIT}
          offset={offset}
          total={total}
          onPageChange={setOffset}
        />
      </Panel>
    </>
  );
}
