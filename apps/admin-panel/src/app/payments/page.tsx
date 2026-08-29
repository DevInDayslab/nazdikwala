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
import { formatCurrency, formatDate, useListPage } from "@/lib/hooks";

export default function PaymentsPage() {
  const { api } = useAuth();
  const paymentsFetcher = useCallback(
    (params: { limit: number; offset: number }) =>
      api.listPayments({ limit: params.limit, offset: params.offset }),
    [api],
  );
  const eventsFetcher = useCallback(
    (params: { limit: number; offset: number }) =>
      api.listPaymentEvents({ limit: params.limit, offset: params.offset }),
    [api],
  );
  const payments = useListPage(paymentsFetcher);
  const events = useListPage(eventsFetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Payments & Ledger"
        description="Razorpay transactions, Direct UPI/COD payments, and webhook events."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Payment records</strong>
        </div>
        {payments.loading ? <LoadingBlock /> : null}
        {payments.error ? <ErrorBlock message={payments.error} /> : null}
        {!payments.loading && !payments.error ? (
          <>
            <DataTable
              rowKey={(row) => String(row.id)}
              rows={payments.rows as Array<Record<string, unknown>>}
              columns={[
                { key: "orderNumber", header: "Order" },
                { key: "provider", header: "Provider" },
                { key: "paymentMode", header: "Mode" },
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
                {
                  key: "createdAt",
                  header: "Created",
                  render: (row) => formatDate(String(row.createdAt)),
                },
              ]}
            />
            <PaginationBar
              offset={payments.offset}
              limit={payments.limit}
              onPageChange={payments.setOffset}
            />
          </>
        ) : null}
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Payment webhook events</strong>
        </div>
        {events.loading ? <LoadingBlock /> : null}
        {events.error ? <ErrorBlock message={events.error} /> : null}
        {!events.loading && !events.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={events.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "eventType", header: "Event" },
              { key: "provider", header: "Provider" },
              { key: "externalId", header: "External ID" },
              { key: "orderId", header: "Order ID" },
              {
                key: "createdAt",
                header: "Processed",
                render: (row) => formatDate(String(row.createdAt)),
              },
            ]}
          />
        ) : null}
      </section>
    </div>
  );
}
