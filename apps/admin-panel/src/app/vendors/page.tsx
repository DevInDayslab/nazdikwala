"use client";

import Link from "next/link";
import { useCallback } from "react";
import { useSearchParams } from "next/navigation";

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

export default function VendorsPage() {
  const { api } = useAuth();
  const searchParams = useSearchParams();
  const initialStatus = searchParams.get("status") ?? "";
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string; status: string }) =>
      api.listVendors({
        limit: params.limit,
        offset: params.offset,
        query: params.query || undefined,
        status: params.status || initialStatus || undefined,
      }),
    [api, initialStatus],
  );
  const page = useListPage(fetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Vendors"
        description="Onboarding, verification, and vendor operations."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <div className={uiStyles.filters}>
            <input
              className={uiStyles.input}
              placeholder="Search shop, phone, ID"
              value={page.query}
              onChange={(e) => {
                page.setOffset(0);
                page.setQuery(e.target.value);
              }}
            />
            <select
              className={uiStyles.select}
              value={page.status || initialStatus}
              onChange={(e) => {
                page.setOffset(0);
                page.setStatus(e.target.value);
              }}
            >
              <option value="">All verification statuses</option>
              <option value="PENDING">Pending</option>
              <option value="VERIFIED">Verified</option>
              <option value="REJECTED">Rejected</option>
              <option value="SUSPENDED">Suspended</option>
            </select>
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
                { key: "name", header: "Shop" },
                { key: "uniqueNazdikwalaId", header: "NW ID" },
                {
                  key: "verificationStatus",
                  header: "Verification",
                  render: (row) => (
                    <StatusBadge status={String(row.verificationStatus)} />
                  ),
                },
                {
                  key: "operationalStatus",
                  header: "Status",
                  render: (row) => (
                    <StatusBadge status={String(row.operationalStatus)} />
                  ),
                },
                { key: "locality", header: "Locality" },
                {
                  key: "createdAt",
                  header: "Created",
                  render: (row) => formatDate(String(row.createdAt)),
                },
                {
                  key: "actions",
                  header: "",
                  render: (row) => (
                    <Link href={`/vendors/${row.id}`}>Open</Link>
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
