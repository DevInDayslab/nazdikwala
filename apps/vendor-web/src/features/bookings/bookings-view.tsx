"use client";

import { useCallback, useEffect, useState } from "react";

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

  const load = useCallback(async () => {
    setError(null);
    setLoading(true);
    try {
      const result =
        tab === "table" ? await listTableBookings() : await listServiceBookings();
      setRows(result.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [tab]);

  useEffect(() => {
    void load();
  }, [tab, load]);

  async function updateStatus(id: string, status: string) {
    if (tab === "table") {
      await updateTableBookingStatus(id, status);
    } else {
      await updateServiceBookingStatus(id, status);
    }
    await load();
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
                        onClick={() => void updateStatus(asString(row.id), "CONFIRMED")}
                        type="button"
                      >
                        Confirm
                      </button>
                      <button
                        className="link-button"
                        onClick={() => void updateStatus(asString(row.id), "CANCELLED")}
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
