"use client";

import { useEffect, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";

import {
  fetchCategories,
  fetchMasterProductRequests,
  fetchMasterProducts,
  reviewMasterProductRequest,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import type { MasterProductRequest } from "@/lib/types";
import {
  EmptyState,
  ErrorState,
  formatDate,
  LoadingState,
  PageHeader,
  Pagination,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

const LIMIT = 25;
type CatalogueTab = "categories" | "master" | "requests";

function parseTab(value: string | null): CatalogueTab {
  if (value === "master" || value === "requests" || value === "categories") {
    return value;
  }
  return "categories";
}

function formatRupees(mrpMinor: number) {
  return `₹${(mrpMinor / 100).toFixed(mrpMinor % 100 === 0 ? 0 : 2)}`;
}

export default function CataloguePage() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const tab = parseTab(searchParams.get("tab"));
  const [categories, setCategories] = useState<Array<Record<string, unknown>>>([]);
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [requests, setRequests] = useState<MasterProductRequest[]>([]);
  const [requestStatus, setRequestStatus] = useState("PENDING");
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);

  function setTab(next: CatalogueTab) {
    setOffset(0);
    const params = new URLSearchParams(searchParams.toString());
    if (next === "categories") {
      params.delete("tab");
    } else {
      params.set("tab", next);
    }
    const query = params.toString();
    router.replace(query ? `/admin/catalogue?${query}` : "/admin/catalogue", {
      scroll: false,
    });
  }

  async function load() {
    setLoading(true);
    setError(null);
    try {
      if (tab === "categories") {
        const result = await fetchCategories();
        setCategories(result.data);
        setTotal(result.data.length);
        return;
      }
      if (tab === "master") {
        const result = await fetchMasterProducts({
          limit: LIMIT,
          offset,
          search: search || undefined,
        });
        setProducts(result.data);
        setTotal(result.total);
        return;
      }
      const result = await fetchMasterProductRequests({
        limit: LIMIT,
        offset,
        status: requestStatus || undefined,
      });
      setRequests(result.data);
      setTotal(result.total);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    setOffset(0);
  }, [tab]);

  useEffect(() => {
    void load();
  }, [tab, offset, search, requestStatus]);

  async function handleReview(
    requestId: string,
    status: "APPROVED" | "REJECTED",
  ) {
    setBusyId(requestId);
    setError(null);
    try {
      await reviewMasterProductRequest(requestId, status);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  return (
    <>
      <PageHeader
        description="PRD categories, master products, and vendor addition requests."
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
          onClick={() => setTab("master")}
          type="button"
        >
          Master products
        </button>
        <button
          className={tab === "requests" ? "tab-button active" : "tab-button"}
          onClick={() => setTab("requests")}
          type="button"
        >
          Addition requests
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

        {tab === "requests" ? (
          <div className="filters-row">
            <select
              value={requestStatus}
              onChange={(e) => {
                setOffset(0);
                setRequestStatus(e.target.value);
              }}
            >
              <option value="PENDING">Pending</option>
              <option value="APPROVED">Approved</option>
              <option value="REJECTED">Rejected</option>
              <option value="">All</option>
            </select>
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
        {tab === "requests" && !loading && requests.length === 0 ? (
          <EmptyState label="No addition requests." />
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

        {tab === "requests" && !loading && requests.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Photo</th>
                  <th>Product</th>
                  <th>MRP</th>
                  <th>Category</th>
                  <th>Status</th>
                  <th>Requested</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {requests.map((request) => (
                  <tr key={request.id}>
                    <td>
                      {resolveMediaUrl(request.imageUrl) ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          alt=""
                          src={resolveMediaUrl(request.imageUrl)!}
                          style={{
                            width: 40,
                            height: 40,
                            objectFit: "cover",
                            borderRadius: 8,
                          }}
                        />
                      ) : (
                        "—"
                      )}
                    </td>
                    <td>
                      <strong>{request.name}</strong>
                      <p className="muted small">{request.description}</p>
                    </td>
                    <td>{formatRupees(request.mrpMinor)}</td>
                    <td>{request.categorySlug ?? "—"}</td>
                    <td>
                      <StatusBadge value={request.status} />
                    </td>
                    <td>{formatDate(request.createdAt)}</td>
                    <td className="actions-cell">
                      {request.status === "PENDING" ? (
                        <>
                          <button
                            className="primary-button small"
                            disabled={busyId === request.id}
                            onClick={() => void handleReview(request.id, "APPROVED")}
                            type="button"
                          >
                            Approve
                          </button>
                          <button
                            className="secondary-button small"
                            disabled={busyId === request.id}
                            onClick={() => void handleReview(request.id, "REJECTED")}
                            type="button"
                          >
                            Deny
                          </button>
                        </>
                      ) : (
                        "—"
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "master" || tab === "requests" ? (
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
