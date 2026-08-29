"use client";

import { useCallback } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  uiStyles,
} from "@/components/ui";
import { useAuth } from "@/lib/auth";
import { formatDate, useListPage } from "@/lib/hooks";

export default function WhatsAppPage() {
  const { api } = useAuth();
  const fetcher = useCallback(
    (params: { limit: number; offset: number }) =>
      api.listWhatsAppEvents({
        limit: params.limit,
        offset: params.offset,
      }),
    [api],
  );
  const page = useListPage(fetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="WhatsApp Operations"
        description="Inbound webhook events and message delivery audit trail."
      />
      <section className={uiStyles.panel}>
        {page.loading ? <LoadingBlock /> : null}
        {page.error ? <ErrorBlock message={page.error} /> : null}
        {!page.loading && !page.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={page.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "eventType", header: "Event" },
              { key: "externalId", header: "External ID" },
              { key: "orderId", header: "Order" },
              { key: "vendorId", header: "Vendor" },
              {
                key: "createdAt",
                header: "Received",
                render: (row) => formatDate(String(row.createdAt)),
              },
            ]}
          />
        ) : null}
      </section>
    </div>
  );
}
