"use client";

import { useCallback, useState } from "react";

import {
  DataTable,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  StatusBadge,
  uiStyles,
} from "@/components/ui";
import { useAuth } from "@/lib/auth";
import { useListPage } from "@/lib/hooks";

export default function CouponsPage() {
  const { api } = useAuth();
  const [form, setForm] = useState({
    code: "",
    discountType: "PERCENTAGE",
    discountValue: "",
    usageLimit: "",
    label: "",
  });
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string }) =>
      api.listCoupons({
        limit: params.limit,
        offset: params.offset,
        query: params.query || undefined,
        fundingSource: "PLATFORM",
      }),
    [api],
  );
  const page = useListPage(fetcher);

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Coupons & Promotions"
        description="Platform-funded coupons (Razorpay orders only per PRD)."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Create platform coupon</strong>
        </div>
        <div className={uiStyles.formGrid}>
          <label>
            Code
            <input
              className={uiStyles.input}
              value={form.code}
              onChange={(e) => setForm({ ...form, code: e.target.value })}
            />
          </label>
          <label>
            Discount type
            <select
              className={uiStyles.select}
              value={form.discountType}
              onChange={(e) => setForm({ ...form, discountType: e.target.value })}
            >
              <option value="PERCENTAGE">Percentage</option>
              <option value="FIXED_AMOUNT">Fixed amount</option>
              <option value="FREE_DELIVERY">Free delivery</option>
            </select>
          </label>
          <label>
            Discount value
            <input
              className={uiStyles.input}
              value={form.discountValue}
              onChange={(e) => setForm({ ...form, discountValue: e.target.value })}
            />
          </label>
        </div>
        <div className={uiStyles.formActions}>
          <button
            type="button"
            className={uiStyles.btnPrimary}
            onClick={() =>
              void api
                .createCoupon({
                  ...form,
                  usageLimit: form.usageLimit
                    ? Number(form.usageLimit)
                    : undefined,
                })
                .then(() => {
                  setForm({
                    code: "",
                    discountType: "PERCENTAGE",
                    discountValue: "",
                    usageLimit: "",
                    label: "",
                  });
                  return page.reload();
                })
            }
          >
            Create coupon
          </button>
        </div>
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <input
            className={uiStyles.input}
            placeholder="Search code"
            value={page.query}
            onChange={(e) => page.setQuery(e.target.value)}
          />
        </div>
        {page.loading ? <LoadingBlock /> : null}
        {page.error ? <ErrorBlock message={page.error} /> : null}
        {!page.loading && !page.error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={page.rows as Array<Record<string, unknown>>}
            columns={[
              { key: "code", header: "Code" },
              { key: "discountType", header: "Type" },
              { key: "discountValue", header: "Value" },
              {
                key: "isActive",
                header: "Status",
                render: (row) => (
                  <StatusBadge status={row.isActive ? "ACTIVE" : "INACTIVE"} />
                ),
              },
              { key: "redemptionCount", header: "Redemptions" },
              {
                key: "actions",
                header: "Actions",
                render: (row) => (
                  <button
                    type="button"
                    className={uiStyles.linkBtn}
                    onClick={() =>
                      void api
                        .setCouponActive(String(row.id), !row.isActive)
                        .then(() => page.reload())
                    }
                  >
                    {row.isActive ? "Deactivate" : "Activate"}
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
