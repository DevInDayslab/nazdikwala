"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";

import {
  asNumber,
  asString,
  EmptyState,
  ErrorState,
  formatMinor,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { MediaThumb } from "@/components/vendor/media-thumb";
import { CatalogProductActions } from "@/features/catalog/catalog-product-actions";
import {
  createCatalogSection,
  deleteCatalogSection,
  deleteProduct,
  listProducts,
  updateProductAvailability,
  updateProductInventory,
} from "@/lib/vendor-api";

export function CatalogView() {
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [sections, setSections] = useState<Array<Record<string, unknown>>>([]);
  const [sectionName, setSectionName] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    setError(null);
    try {
      const result = await listProducts();
      setProducts(result.data ?? []);
      setSections(result.sections ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  async function toggle(product: Record<string, unknown>) {
    try {
      await updateProductAvailability(asString(product.id), !Boolean(product.isAvailable));
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  async function saveStock(product: Record<string, unknown>, stock: string) {
    try {
      await updateProductInventory(asString(product.id), {
        stockQuantity: Number(stock) || 0,
      });
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  if (loading) return <LoadingState />;

  return (
    <>
      <PageHeader
        title="Catalog"
        description="Products, sections, and availability."
        action={
          <Link className="primary-button small" href="/catalog/new">
            Add item
          </Link>
        }
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel
        action={
          <div className="filters-row filters-row--inline-pair" style={{ marginBottom: 0 }}>
            <input
              onChange={(event) => setSectionName(event.target.value)}
              placeholder="New section"
              value={sectionName}
            />
            <button
              className="secondary-button small"
              onClick={() =>
                void (async () => {
                  if (!sectionName.trim()) return;
                  await createCatalogSection(sectionName.trim());
                  setSectionName("");
                  await load();
                })()
              }
              type="button"
            >
              Add section
            </button>
          </div>
        }
        title="Sections"
      >
        {sections.length === 0 ? (
          <EmptyState label="No sections yet." />
        ) : (
          <div className="actions-row">
            {sections.map((section) => (
              <span className="badge" key={asString(section.id)}>
                {asString(section.name)}{" "}
                <button
                  className="link-button"
                  onClick={() =>
                    void (async () => {
                      await deleteCatalogSection(asString(section.id));
                      await load();
                    })()
                  }
                  type="button"
                >
                  ×
                </button>
              </span>
            ))}
          </div>
        )}
      </Panel>
      <Panel title="Products">
        {products.length === 0 ? (
          <EmptyState label="No products yet." />
        ) : (
          <div className="table-wrap table-wrap--menus">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Price</th>
                  <th>Stock</th>
                  <th>Status</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {products.map((product) => (
                  <tr key={asString(product.id)}>
                    <td>
                      <div className="catalog-product-name-cell">
                        <MediaThumb
                          className="catalog-product-thumb"
                          fallback="icon"
                          imageUrl={asString(product.imageUrl) || null}
                        />
                        <span>{asString(product.name || product.title)}</span>
                      </div>
                    </td>
                    <td>{formatMinor(asNumber(product.priceMinor))}</td>
                    <td>
                      <input
                        className="catalog-stock-input"
                        defaultValue={asNumber(product.stockQuantity ?? product.stockLeft)}
                        inputMode="numeric"
                        onBlur={(event) => void saveStock(product, event.target.value)}
                        type="text"
                      />
                    </td>
                    <td>
                      <StatusBadge
                        value={product.isAvailable === false ? "UNAVAILABLE" : "AVAILABLE"}
                      />
                    </td>
                    <td className="actions-cell">
                      <CatalogProductActions
                        isAvailable={product.isAvailable !== false}
                        onDelete={() =>
                          void (async () => {
                            await deleteProduct(asString(product.id));
                            await load();
                          })()
                        }
                        onToggle={() => void toggle(product)}
                        productId={asString(product.id)}
                      />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}
