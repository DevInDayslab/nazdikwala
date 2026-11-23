"use client";

import { useCallback, useEffect, useRef, useState } from "react";

import {
  asString,
  EmptyState,
  ErrorState,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { paintThenSync } from "@/lib/optimistic";
import {
  listServiceBookings,
  listTableBookings,
  updateServiceBookingStatus,
  updateTableBookingStatus,
} from "@/lib/vendor-api";

export function BookingsView() {
  const [tab, setTab] = useState<"table" | "service">("table");
  const [rows, setRows] = useState<Array<Record<string, unknown>>>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const cache = useRef<Partial<Record<"table" | "service", Array<Record<string, unknown>>>>>({});
  const requestEpoch = useRef(0);

  const load = useCallback(async () => {
    const epoch = ++requestEpoch.current;
    setError(null);
    if (!cache.current[tab]) setLoading(true);
    try {
      const result =
        tab === "table" ? await listTableBookings() : await listServiceBookings();
      if (epoch !== requestEpoch.current) return;
      const next = result.data ?? [];
      cache.current[tab] = next;
      setRows(next);
    } catch (err) {
      if (epoch !== requestEpoch.current) return;
      setError(getApiErrorMessage(err));
    } finally {
      if (epoch === requestEpoch.current) setLoading(false);
    }
  }, [tab]);

  useEffect(() => {
    const cached = cache.current[tab];
    if (cached) {
      setRows(cached);
      setLoading(false);
    }
    void load();
  }, [tab, load]);

  function updateStatus(id: string, status: string) {
    const previous = rows;
    setError(null);
    const next = rows.map((row) => (asString(row.id) === id ? { ...row, status } : row));
    paintThenSync(
      () => {
        cache.current[tab] = next;
        setRows(next);
      },
      () =>
        tab === "table"
          ? updateTableBookingStatus(id, status)
          : updateServiceBookingStatus(id, status),
      () => {
        cache.current[tab] = previous;
        setRows(previous);
      },
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  return (
    <>
      <PageHeader title="Bookings" description="Table and service bookings." />
      <div className="tab-row">
        <button
          className={tab === "table" ? "tab-button active" : "tab-button"}
          onClick={() => setTab("table")}
          type="button"
        >
          Tables
        </button>
        <button
          className={tab === "service" ? "tab-button active" : "tab-button"}
          onClick={() => setTab("service")}
          type="button"
        >
          Services
        </button>
      </div>
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {loading ? (
          <LoadingState embedded />
        ) : rows.length === 0 ? (
          <EmptyState label="No bookings." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Customer</th>
                  <th>When</th>
                  <th>Status</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {rows.map((row) => (
                  <tr key={asString(row.id)}>
                    <td>{asString(row.customerName || row.name, "Customer")}</td>
                    <td>{asString(row.scheduledAt || row.createdAt, "—")}</td>
                    <td>
                      <StatusBadge value={asString(row.status, "PENDING")} />
                    </td>
                    <td className="actions-cell">
                      <button
                        className="link-button"
                        onClick={() => updateStatus(asString(row.id), "CONFIRMED")}
                        type="button"
                      >
                        Confirm
                      </button>
                      <button
                        className="link-button"
                        onClick={() => updateStatus(asString(row.id), "CANCELLED")}
                        type="button"
                      >
                        Cancel
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}
