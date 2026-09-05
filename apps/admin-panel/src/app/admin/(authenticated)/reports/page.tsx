"use client";

import { useEffect, useState } from "react";

import { fetchReports, resolveReport } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import type { Report } from "@/lib/types";
import {
  EmptyState,
  ErrorState,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

export default function ReportsPage() {
  const [reports, setReports] = useState<Report[]>([]);
  const [status, setStatus] = useState("PENDING");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchReports(status || undefined);
      setReports(result.data);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, [status]);

  async function handleResolve(
    reportId: string,
    resolveStatus: "REVIEWING" | "RESOLVED" | "DISMISSED",
  ) {
    try {
      await resolveReport(reportId, resolveStatus);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        description="Moderation queue for fraud and trust reports."
        title="Reports"
      />
      <Panel>
        <div className="filters-row">
          <select value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="PENDING">Pending</option>
            <option value="REVIEWING">Reviewing</option>
            <option value="RESOLVED">Resolved</option>
            <option value="DISMISSED">Dismissed</option>
            <option value="">All</option>
          </select>
        </div>

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && reports.length === 0 ? <EmptyState /> : null}

        {!loading && reports.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Reason</th>
                  <th>Details</th>
                  <th>Status</th>
                  <th>Vendor</th>
                  <th>Created</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {reports.map((report) => (
                  <tr key={report.id}>
                    <td>{report.reason}</td>
                    <td>{report.details ?? "—"}</td>
                    <td><StatusBadge value={report.status} /></td>
                    <td>{report.vendorId ?? "—"}</td>
                    <td>{formatDate(report.createdAt)}</td>
                    <td className="actions-cell">
                      <button
                        className="secondary-button small"
                        onClick={() => void handleResolve(report.id, "REVIEWING")}
                        type="button"
                      >
                        Review
                      </button>
                      <button
                        className="primary-button small"
                        onClick={() => void handleResolve(report.id, "RESOLVED")}
                        type="button"
                      >
                        Resolve
                      </button>
                      <button
                        className="secondary-button small"
                        onClick={() => void handleResolve(report.id, "DISMISSED")}
                        type="button"
                      >
                        Dismiss
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </Panel>
    </>
  );
}
