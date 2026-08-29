"use client";

import { useCallback } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import { useAuth } from "@/lib/auth";
import { formatDate, useListPage } from "@/lib/hooks";

export default function JobsPage() {
  const { api } = useAuth();
  const jobsFetcher = useCallback(
    (params: { limit: number; offset: number; query: string; status: string }) =>
      api.listJobs({
        limit: params.limit,
        offset: params.offset,
        query: params.query || undefined,
        status: params.status || undefined,
      }),
    [api],
  );
  const servicesFetcher = useCallback(
    (params: { limit: number; offset: number; query: string }) =>
      api.listServices({
        limit: params.limit,
        offset: params.offset,
        query: params.query || undefined,
      }),
    [api],
  );
  const jobs = useListPage(jobsFetcher);
  const services = useListPage(servicesFetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Jobs & Services"
        description="Moderate job listings and service provider catalog entries."
      />

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Job listings</strong>
          <input
            className={uiStyles.input}
            placeholder="Search title"
            value={jobs.query}
            onChange={(e) => jobs.setQuery(e.target.value)}
          />
        </div>
        {jobs.loading ? <LoadingBlock /> : null}
        {jobs.error ? <ErrorBlock message={jobs.error} /> : null}
        {!jobs.loading && !jobs.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={jobs.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "title", header: "Title" },
              { key: "vendorName", header: "Vendor" },
              {
                key: "status",
                header: "Status",
                render: (row) => <StatusBadge status={String(row.status)} />,
              },
              { key: "location", header: "Location" },
              {
                key: "isBoosted",
                header: "Boosted",
                render: (row) => (row.isBoosted ? "Yes" : "No"),
              },
              {
                key: "createdAt",
                header: "Posted",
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
                        .updateJobStatus(String(row.id), "EXPIRED")
                        .then(() => jobs.reload())
                    }
                  >
                    Expire
                  </button>
                ),
              },
            ]}
          />
        ) : null}
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Services</strong>
        </div>
        {services.loading ? <LoadingBlock /> : null}
        {services.error ? <ErrorBlock message={services.error} /> : null}
        {!services.loading && !services.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={services.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "name", header: "Service" },
              { key: "vendorName", header: "Vendor" },
              { key: "price", header: "Price" },
              {
                key: "isAvailable",
                header: "Availability",
                render: (row) => (
                  <StatusBadge status={row.isAvailable ? "AVAILABLE" : "UNAVAILABLE"} />
                ),
              },
            ]}
          />
        ) : null}
      </section>
    </div>
  );
}
