"use client";

import { useCallback, useState } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import type { ReportRow } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatDate, useResource } from "@/lib/hooks";

export default function ReportsPage() {
  const { api } = useAuth();
  const [status, setStatus] = useState("PENDING");
  const loader = useCallback(
    () => api.listReports(status || undefined),
    [api, status],
  );
  const {
    data,
    loading,
    error,
    reload,
  } = useResource<{ data: ReportRow[] }>(loader, [loader]);
  const rows = data?.data ?? [];

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Reports & Moderation"
        description="Fraud reports, fake listings, and user/vendor complaints."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <select
            className={uiStyles.select}
            value={status}
            onChange={(e) => setStatus(e.target.value)}
          >
            <option value="">All</option>
            <option value="PENDING">Pending</option>
            <option value="REVIEWING">Reviewing</option>
            <option value="RESOLVED">Resolved</option>
            <option value="DISMISSED">Dismissed</option>
          </select>
        </div>
        {loading ? <LoadingBlock /> : null}
        {error ? <ErrorBlock message={error} /> : null}
        {!loading && !error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={rows as unknown as Array<Record<string, unknown>>}
            columns={[
              { key: "reason", header: "Reason" },
              {
                key: "status",
                header: "Status",
                render: (row) => <StatusBadge status={String(row.status)} />,
              },
              { key: "details", header: "Details" },
              {
                key: "createdAt",
                header: "Reported",
                render: (row) => formatDate(String(row.createdAt)),
              },
              {
                key: "actions",
                header: "Actions",
                render: (row) => (
                  <button
                    type="button"
                    className={uiStyles.linkBtn}
                    onClick={() =>
                      void api
                        .resolveReport(String(row.id), "RESOLVED")
                        .then(() => reload())
                    }
                  >
                    Resolve
                  </button>
                ),
              },
            ]}
          />
        ) : null}
      </section>
    </div>
  );
}
