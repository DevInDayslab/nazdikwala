"use client";

import { useCallback } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  PaginationBar,
  uiStyles,
} from "@/components/ui";
import { useAuth } from "@/lib/auth";
import { formatDate, useListPage } from "@/lib/hooks";

export default function AuditPage() {
  const { api } = useAuth();
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string }) =>
      api.listAuditLogs({
        limit: params.limit,
        offset: params.offset,
        query: params.query || undefined,
      }),
    [api],
  );
  const page = useListPage(fetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Audit Logs"
        description="Sensitive admin actions with before/after values."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <input
            className={uiStyles.input}
            placeholder="Search action, entity, ID"
            value={page.query}
            onChange={(e) => page.setQuery(e.target.value)}
          />
        </div>
        {page.loading ? <LoadingBlock /> : null}
        {page.error ? <ErrorBlock message={page.error} /> : null}
        {!page.loading && !page.error ? (
          <>
            <DataTable
              rowKey={(row) => String(row.id)}
              rows={page.rows as Array<Record<string, unknown>>}
              columns={[
                {
                  key: "createdAt",
                  header: "When",
                  render: (row) => formatDate(String(row.createdAt)),
                },
                { key: "action", header: "Action" },
                { key: "entityType", header: "Entity" },
                { key: "entityId", header: "Entity ID" },
                {
                  key: "adminName",
                  header: "Admin",
                  render: (row) =>
                    String(row.adminName ?? row.adminPhone ?? "—"),
                },
                {
                  key: "afterValue",
                  header: "After",
                  render: (row) => (
                    <code style={{ fontSize: "0.75rem" }}>
                      {JSON.stringify(row.afterValue)}
                    </code>
                  ),
                },
              ]}
            />
            <PaginationBar
              offset={page.offset}
              limit={page.limit}
              onPageChange={page.setOffset}
            />
          </>
        ) : null}
      </section>
    </div>
  );
}
