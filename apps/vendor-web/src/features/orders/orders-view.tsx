"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import Link from "next/link";

import {
  asNumber,
  asRecord,
  asString,
  EmptyState,
  ErrorState,
  formatMinor,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  orderMatchesVendorListTab,
  type VendorOrderListTab,
} from "@/lib/vendor-order-buckets";
import { subscribeSse } from "@/lib/sse";
import { listOrders } from "@/lib/vendor-api";

/** Same buckets as the vendor app list API (`pending` | `active` | `completed` | `all`). */
const STATUSES = [
  { id: "active", label: "Active" },
  { id: "pending", label: "New" },
  { id: "completed", label: "Completed" },
  { id: "all", label: "All" },
] as const satisfies ReadonlyArray<{ id: VendorOrderListTab; label: string }>;

export function OrdersView() {
  const [status, setStatus] = useState<VendorOrderListTab>("active");
  const [orders, setOrders] = useState<Array<Record<string, unknown>>>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const cache = useRef(new Map<VendorOrderListTab, Array<Record<string, unknown>>>());
  const requestEpoch = useRef(0);

  const fetchOrders = useCallback(
    async (silent: boolean) => {
      const epoch = ++requestEpoch.current;
      if (!silent && !cache.current.has(status)) setLoading(true);
      setError(null);
      try {
        const result = await listOrders(status);
        const rows = result.data ?? [];
        if (epoch !== requestEpoch.current) return;
        const visible =
          status === "all"
            ? rows
            : rows.filter((item) =>
                orderMatchesVendorListTab(asString(item.orderStatus), status),
              );
        cache.current.set(status, visible);
        setOrders(visible);
      } catch (err) {
        if (epoch !== requestEpoch.current || silent) return;
        setError(getApiErrorMessage(err));
      } finally {
        if (epoch === requestEpoch.current) setLoading(false);
      }
    },
    [status],
  );

  useEffect(() => {
    void fetchOrders(false);
  }, [fetchOrders]);

  useEffect(() => {
    return subscribeSse("/vendors/me/events", () => {
      void fetchOrders(true);
    });
  }, [fetchOrders]);

  return (
    <>
      <PageHeader title="Orders" description="Accept, pack, and fulfill the same orders as the vendor app." />
      <div className="tab-row">
        {STATUSES.map((item) => (
          <button
            className={status === item.id ? "tab-button active" : "tab-button"}
            key={item.id}
            onClick={() => {
              setStatus(item.id);
              const cached = cache.current.get(item.id);
              if (cached) {
                setOrders(cached);
                setLoading(false);
                return;
              }
              setOrders([]);
              setLoading(true);
            }}
            type="button"
          >
            {item.label}
          </button>
        ))}
      </div>
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {loading ? (
          <LoadingState embedded />
        ) : orders.length === 0 ? (
          <EmptyState label="No orders in this status." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Customer</th>
                  <th>Total</th>
                  <th>Status</th>
                  <th>Payment</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {orders.map((item) => {
                  const customer = asRecord(item.customer);
                  const id = asString(item.id);
                  return (
                    <tr key={id}>
                      <td>{asString(item.orderNumber)}</td>
                      <td>
                        {asString(
                          customer?.name || item.customerName,
                          "Customer",
                        )}
                      </td>
                      <td>{formatMinor(asNumber(item.totalAmountMinor))}</td>
                      <td>
                        <StatusBadge value={asString(item.orderStatus, "—")} />
                      </td>
                      <td>{asString(item.paymentStatus, "—")}</td>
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
