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
import type { CategoryRow } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { useResource } from "@/lib/hooks";

export default function CategoriesPage() {
  const { api } = useAuth();
  const [form, setForm] = useState({
    name: "",
    slug: "",
    vendorKind: "SHOP",
  });
  const loader = useCallback(() => api.listCategories(), [api]);
  const {
    data,
    loading,
    error,
    reload,
  } = useResource<{ data: CategoryRow[] }>(loader, [loader]);
  const rows = data?.data ?? [];

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Categories"
        description="Retail and service category management."
      />
      <section className={uiStyles.panel}>
        <div className={uiStyles.panelHeader}>
          <strong>Add category</strong>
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
            Slug
            <input
              className={uiStyles.input}
              value={form.slug}
              onChange={(e) => setForm({ ...form, slug: e.target.value })}
            />
          </label>
          <label>
            Vendor kind
            <select
              className={uiStyles.select}
              value={form.vendorKind}
              onChange={(e) => setForm({ ...form, vendorKind: e.target.value })}
            >
              <option value="SHOP">Shop</option>
              <option value="SERVICE_PROVIDER">Service provider</option>
            </select>
          </label>
        </div>
        <div className={uiStyles.formActions}>
          <button
            type="button"
            className={uiStyles.btnPrimary}
            onClick={() =>
              void api
                .upsertCategory({
                  name: form.name,
                  slug: form.slug,
                  vendorKind: form.vendorKind,
                })
                .then(() => {
                  setForm({ name: "", slug: "", vendorKind: "SHOP" });
                  void reload();
                })
            }
          >
            Save category
          </button>
        </div>
      </section>

      <section className={uiStyles.panel}>
        {loading ? <LoadingBlock /> : null}
        {error ? <ErrorBlock message={error} /> : null}
        {!loading && !error ? (
          <DataTable
            rowKey={(row) => String(row.id)}
            rows={rows as unknown as Array<Record<string, unknown>>}
            columns={[
              { key: "name", header: "Name" },
              { key: "slug", header: "Slug" },
              { key: "vendorKind", header: "Kind" },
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
