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

export default function AdsPage() {
  const { api } = useAuth();
  const fetcher = useCallback(
    (params: { limit: number; offset: number; status: string }) =>
      api.listAdCampaigns({
        limit: params.limit,
        offset: params.offset,
        status: params.status || undefined,
      }),
    [api],
  );
  const page = useListPage(fetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Ads & Monetization"
        description="Campaign approval, spend tracking, and sponsored inventory (max 3 per discovery)."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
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
            <option value="ACTIVE">Active</option>
            <option value="PAUSED">Paused</option>
            <option value="COMPLETED">Completed</option>
          </select>
        </div>
        {page.loading ? <LoadingBlock /> : null}
        {page.error ? <ErrorBlock message={page.error} /> : null}
        {!page.loading && !page.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={page.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "name", header: "Campaign" },
              { key: "vendorName", header: "Vendor" },
              {
                key: "status",
                header: "Status",
                render: (row) => <StatusBadge status={String(row.status)} />,
              },
              {
                key: "budgetMinor",
                header: "Budget (paise)",
              },
              { key: "spentMinor", header: "Spent (paise)" },
              {
                key: "analytics",
                header: "Impressions / Clicks",
                render: (row) => {
                  const analytics = row.analytics as {
                    impressions: number;
                    clicks: number;
                  };
                  return `${analytics.impressions} / ${analytics.clicks}`;
                },
              },
              {
                key: "startsAt",
                header: "Starts",
                render: (row) => formatDate(String(row.startsAt)),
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
                        .updateAdCampaignStatus(String(row.id), "ACTIVE")
                        .then(() => page.reload())
                    }
                  >
                    Approve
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
