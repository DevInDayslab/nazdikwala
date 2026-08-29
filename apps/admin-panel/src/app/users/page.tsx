"use client";

import { useCallback } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  PaginationBar,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import { useAuth } from "@/lib/auth";
import { formatDate, useListPage } from "@/lib/hooks";

export default function UsersPage() {
  const { api } = useAuth();
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string; status: string }) =>
      api.listUsers({
        limit: params.limit,
        offset: params.offset,
        query: params.query || undefined,
        status: params.status || undefined,
      }),
    [api],
  );
  const page = useListPage(fetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader title="Users" description="Search, review, and block customer accounts." />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <div className={uiStyles.filters}>
            <input
              className={uiStyles.input}
              placeholder="Search name or phone"
              value={page.query}
              onChange={(e) => {
                page.setOffset(0);
                page.setQuery(e.target.value);
              }}
            />
            <select
              className={uiStyles.select}
              value={page.status}
              onChange={(e) => {
                page.setOffset(0);
                page.setStatus(e.target.value);
              }}
            >
              <option value="">All statuses</option>
              <option value="active">Active</option>
              <option value="blocked">Blocked</option>
            </select>
            <button type="button" className={uiStyles.btnGhost} onClick={() => void page.reload()}>
              Refresh
            </button>
          </div>
        </div>
        {page.loading ? <LoadingBlock /> : null}
        {page.error ? <ErrorBlock message={page.error} /> : null}
        {!page.loading && !page.error ? (
          <>
            <DataTable
              rowKey={(row) => String(row.id)}
              rows={page.rows as Array<Record<string, unknown>>}
              columns={[
                { key: "name", header: "Name" },
                { key: "phone", header: "Phone" },
                { key: "role", header: "Role" },
                {
                  key: "isActive",
                  header: "Status",
                  render: (row) => (
                    <StatusBadge status={row.isActive ? "ACTIVE" : "BLOCKED"} />
                  ),
                },
                {
                  key: "createdAt",
                  header: "Joined",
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
                          .setUserActive(String(row.id), !row.isActive)
                          .then(() => page.reload())
                      }
                    >
                      {row.isActive ? "Block" : "Unblock"}
                    </button>
                  ),
                },
              ]}
            />
            <PaginationBar
              offset={page.offset}
              limit={page.limit}
              total={page.total}
              onPageChange={page.setOffset}
            />
          </>
        ) : null}
      </section>
    </div>
  );
}
