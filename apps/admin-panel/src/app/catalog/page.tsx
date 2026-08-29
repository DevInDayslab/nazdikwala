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

export default function CatalogPage() {
  const { api } = useAuth();
  const [form, setForm] = useState({
    name: "",
    brand: "",
    categorySlug: "",
    barcode: "",
    suggestedMrp: "",
  });
  const fetcher = useCallback(
    (params: { limit: number; offset: number; query: string }) =>
      api.listMasterProducts({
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
        title="Master Products"
        description="Canonical FMCG catalog for vendor attach and pricing metadata."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Add master product</strong>
        </div>
        <div className={uiStyles.formGrid}>
          <label>
            Name
            <input
              className={uiStyles.input}
              value={form.name}
              onChange={(e) => setForm({ ...form, name: e.target.value })}
            />
          </label>
          <label>
            Brand
            <input
              className={uiStyles.input}
              value={form.brand}
              onChange={(e) => setForm({ ...form, brand: e.target.value })}
            />
          </label>
          <label>
            Category slug
            <input
              className={uiStyles.input}
              value={form.categorySlug}
              onChange={(e) => setForm({ ...form, categorySlug: e.target.value })}
            />
          </label>
          <label>
            Barcode
            <input
              className={uiStyles.input}
              value={form.barcode}
              onChange={(e) => setForm({ ...form, barcode: e.target.value })}
            />
          </label>
          <label>
            Suggested MRP
            <input
              className={uiStyles.input}
              value={form.suggestedMrp}
              onChange={(e) => setForm({ ...form, suggestedMrp: e.target.value })}
            />
          </label>
        </div>
        <div className={uiStyles.formActions}>
          <button
            type="button"
            className={uiStyles.btnPrimary}
            onClick={() =>
              void api.upsertMasterProduct(form).then(() => {
                setForm({
                  name: "",
                  brand: "",
                  categorySlug: "",
                  barcode: "",
                  suggestedMrp: "",
                });
                void page.reload();
              })
            }
          >
            Save product
          </button>
        </div>
      </section>

      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <input
            className={uiStyles.input}
            placeholder="Search name, brand, barcode"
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
              { key: "name", header: "Name" },
              { key: "brand", header: "Brand" },
              { key: "categorySlug", header: "Category" },
              { key: "barcode", header: "Barcode" },
              { key: "suggestedMrp", header: "MRP" },
              {
                key: "isActive",
                header: "Status",
                render: (row) => (
                  <StatusBadge status={row.isActive ? "ACTIVE" : "INACTIVE"} />
                ),
              },
            ]}
          />
        ) : null}
      </section>
    </div>
  );
}
