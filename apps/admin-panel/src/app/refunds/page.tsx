"use client";

import Link from "next/link";
import { useCallback, useEffect, useState } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  PaginationBar,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import type { OrderRow } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatCurrency, formatDate, useListPage } from "@/lib/hooks";

export default function RefundsPage() {
  const { api } = useAuth();
  const [disputed, setDisputed] = useState<OrderRow[]>([]);
  const fetcher = useCallback(
    (params: { limit: number; offset: number; status: string }) =>
      api.listRefunds({
        limit: params.limit,
        offset: params.offset,
        status: params.status || undefined,
      }),
    [api],
  );
  const page = useListPage(fetcher);

  useEffect(() => {
    void api.listDisputedOrders().then((result) => setDisputed(result.data));
  }, [api]);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Refunds & Disputes"
        description="Payment disputes and refund history."
      />

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Active payment disputes</strong>
        </div>
        {disputed.length === 0 ? (
          <div className={uiStyles.empty}>No disputed orders.</div>
        ) : (
          <div className={uiStyles.tableWrap}>
            <table className={uiStyles.table}>
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Payment status</th>
                  <th>Total</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {disputed.map((order) => (
                  <tr key={order.id}>
                    <td>{order.orderNumber}</td>
                    <td>
                      <StatusBadge status={order.paymentStatus} />
                    </td>
                    <td>{formatCurrency(order.total)}</td>
                    <td>
                      <Link href={`/orders/${order.id}`}>Resolve</Link>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <div className={uiStyles.filters}>
            <strong>Refunds</strong>
            <select
              className={uiStyles.select}
              value={page.status}
              onChange={(e) => {
                page.setOffset(0);
                page.setStatus(e.target.value);
              }}
            >
              <option value="">All statuses</option>
              <option value="PENDING">Pending</option>
              <option value="PROCESSED">Processed</option>
              <option value="FAILED">Failed</option>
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
                { key: "orderNumber", header: "Order" },
                { key: "provider", header: "Provider" },
                {
                  key: "status",
                  header: "Status",
                  render: (row) => <StatusBadge status={String(row.status)} />,
                },
                {
                  key: "amount",
                  header: "Amount",
                  render: (row) => formatCurrency(String(row.amount)),
                },
                { key: "reason", header: "Reason" },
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
              onPageChange={page.setOffset}
            />
          </>
        ) : null}
      </section>
    </div>
  );
}
