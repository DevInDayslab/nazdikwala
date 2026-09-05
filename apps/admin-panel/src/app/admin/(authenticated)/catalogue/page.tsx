"use client";

import { useEffect, useState } from "react";

import { fetchCategories, fetchMasterProducts } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  EmptyState,
  ErrorState,
  LoadingState,
  PageHeader,
  Pagination,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

const LIMIT = 25;

export default function CataloguePage() {
  const [tab, setTab] = useState<"categories" | "master">("categories");
  const [categories, setCategories] = useState<Array<Record<string, unknown>>>([]);
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        if (tab === "categories") {
          const result = await fetchCategories();
          if (!active) return;
          setCategories(result.data);
          setTotal(result.data.length);
        } else {
          const result = await fetchMasterProducts({
            limit: LIMIT,
            offset,
            search: search || undefined,
          });
          if (!active) return;
          setProducts(result.data);
          setTotal(result.total);
        }
      } catch (err) {
        if (!active) return;
        setError(getApiErrorMessage(err));
      } finally {
        if (active) setLoading(false);
      }
    })();
    return () => {
      active = false;
    };
  }, [tab, offset, search]);

  return (
    <>
      <PageHeader
        description="PRD categories and master product catalogue."
        title="Catalogue"
      />

      <div className="tab-row">
        <button
          className={tab === "categories" ? "tab-button active" : "tab-button"}
          onClick={() => setTab("categories")}
          type="button"
        >
          Categories
        </button>
        <button
          className={tab === "master" ? "tab-button active" : "tab-button"}
          onClick={() => {
            setOffset(0);
            setTab("master");
          }}
          type="button"
        >
          Master products
        </button>
      </div>

      <Panel>
        {tab === "master" ? (
          <div className="filters-row">
            <input
              placeholder="Search master products"
              value={search}
              onChange={(e) => {
                setOffset(0);
                setSearch(e.target.value);
              }}
            />
          </div>
        ) : null}

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}

        {tab === "categories" && !loading && categories.length === 0 ? (
          <EmptyState />
        ) : null}
        {tab === "master" && !loading && products.length === 0 ? (
          <EmptyState />
        ) : null}

        {tab === "categories" && !loading && categories.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Slug</th>
                  <th>Vendor kind</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {categories.map((category) => (
                  <tr key={category.id as string}>
                    <td>{category.name as string}</td>
                    <td>{category.slug as string}</td>
                    <td>{category.vendorKind as string}</td>
                    <td>
                      <StatusBadge
                        value={category.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "master" && !loading && products.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Brand</th>
                  <th>Category</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {products.map((product) => (
                  <tr key={product.id as string}>
                    <td>{product.name as string}</td>
                    <td>{(product.brand as string) ?? "—"}</td>
                    <td>{(product.categorySlug as string) ?? "—"}</td>
                    <td>
                      <StatusBadge
                        value={product.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "master" ? (
          <Pagination
            limit={LIMIT}
            offset={offset}
            total={total}
            onPageChange={setOffset}
          />
        ) : null}
      </Panel>
    </>
  );
}
