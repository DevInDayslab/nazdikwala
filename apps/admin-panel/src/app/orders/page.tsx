"use client";

import Link from "next/link";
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
import { formatCurrency, formatDate, useListPage } from "@/lib/hooks";

export default function OrdersPage() {
  const { api } = useAuth();
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string; status: string }) =>
      api.listOrders({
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
      <PageHeader title="Orders" description="Full order list with filters and detail views." />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <div className={uiStyles.filters}>
            <input
              className={uiStyles.input}
              placeholder="Search order number"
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
              <option value="">All order statuses</option>
              <option value="PENDING_VENDOR_ACCEPTANCE">Pending acceptance</option>
              <option value="CONFIRMED">Confirmed</option>
              <option value="PACKING">Packing</option>
              <option value="OUT_FOR_DELIVERY">Out for delivery</option>
              <option value="DELIVERED">Delivered</option>
              <option value="COMPLETED">Completed</option>
              <option value="CANCELLED">Cancelled</option>
              <option value="DISPUTED">Disputed</option>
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
                {
                  key: "orderNumber",
                  header: "Order",
                  render: (row) => (
                    <Link href={`/orders/${row.id}`}>{String(row.orderNumber)}</Link>
                  ),
                },
                {
                  key: "orderStatus",
                  header: "Order status",
                  render: (row) => <StatusBadge status={String(row.orderStatus)} />,
                },
                {
                  key: "paymentStatus",
                  header: "Payment",
                  render: (row) => <StatusBadge status={String(row.paymentStatus)} />,
                },
                { key: "paymentMode", header: "Mode" },
                {
                  key: "total",
                  header: "Total",
                  render: (row) => formatCurrency(String(row.total)),
                },
                {
                  key: "createdAt",
                  header: "Created",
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
