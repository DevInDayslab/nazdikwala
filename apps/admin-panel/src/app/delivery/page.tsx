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

export default function DeliveryPage() {
  const { api } = useAuth();
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string; status: string }) =>
      api.listDeliveryPartners({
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
      <PageHeader
        title="Delivery Partners"
        description="Applications, verification, availability, and cash limits."
      />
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
              <option value="">All verification statuses</option>
              <option value="PENDING">Pending</option>
              <option value="VERIFIED">Verified</option>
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
                { key: "name", header: "Name" },
                { key: "phone", header: "Phone" },
                {
                  key: "verificationStatus",
                  header: "Verification",
                  render: (row) => (
                    <StatusBadge status={String(row.verificationStatus)} />
                  ),
                },
                {
                  key: "availabilityStatus",
                  header: "Availability",
                  render: (row) => (
                    <StatusBadge status={String(row.availabilityStatus)} />
                  ),
                },
                { key: "cashInHand", header: "Cash in hand" },
                { key: "cashLimit", header: "Cash limit" },
                {
                  key: "actions",
                  header: "Actions",
                  render: (row) => (
                    <button
                      type="button"
                      className={uiStyles.linkBtn}
                      onClick={() =>
                        void api
                          .updateDeliveryPartner(String(row.id), {
                            verificationStatus: "VERIFIED",
                          })
                          .then(() => page.reload())
                      }
                    >
                      Verify
                    </button>
                  ),
                },
                {
                  key: "createdAt",
                  header: "Joined",
                  render: (row) => formatDate(String(row.createdAt)),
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
