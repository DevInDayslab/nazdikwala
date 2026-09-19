"use client";

import { useCallback, useEffect, useState } from "react";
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
import { subscribeSse } from "@/lib/sse";
import { listOrders } from "@/lib/vendor-api";

const STATUSES = [
  { id: "PENDING_VENDOR_ACCEPTANCE", label: "New" },
  { id: "CONFIRMED", label: "Confirmed" },
  { id: "PACKING", label: "Packing" },
  { id: "OUT_FOR_DELIVERY", label: "Out" },
  { id: "DELIVERED", label: "Delivered" },
  { id: "", label: "All" },
];

export function OrdersView() {
  const [status, setStatus] = useState("PENDING_VENDOR_ACCEPTANCE");
  const [orders, setOrders] = useState<Array<Record<string, unknown>>>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setError(null);
    try {
      const result = await listOrders(status || undefined);
      setOrders(result.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [status]);

  useEffect(() => {
    setLoading(true);
    void load();
  }, [load]);

  useEffect(() => {
    return subscribeSse("/vendors/me/events", () => {
      void load();
    });
  }, [load]);

  return (
    <>
      <PageHeader title="Orders" description="Accept, pack, and fulfill the same orders as the vendor app." />
      <div className="tab-row">
        {STATUSES.map((item) => (
          <button
            className={status === item.id ? "tab-button active" : "tab-button"}
            key={item.label}
            onClick={() => setStatus(item.id)}
            type="button"
          >
            {item.label}
          </button>
        ))}
      </div>
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {loading ? (
          <LoadingState />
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
