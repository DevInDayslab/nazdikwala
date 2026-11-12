"use client";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";

import {
  asNumber,
  asString,
  EmptyState,
  ErrorState,
  LoadingState,
  PageHeader,
  Panel,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { paintThenSync } from "@/lib/optimistic";
import { MediaThumb } from "@/components/vendor/media-thumb";
import { CatalogProductActions } from "@/features/catalog/catalog-product-actions";
import { CatalogStatusMenu } from "@/features/catalog/catalog-status-menu";
import {
  productGradient,
  productInitials,
  rupeesToMinor,
} from "@/features/catalog/catalog-row";
import {
  createCatalogSection,
  deleteCatalogSection,
  deleteProduct,
  listProducts,
  updateProduct,
  updateProductAvailability,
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

  function patchProduct(productId: string, patch: Record<string, unknown>, request: () => Promise<unknown>) {
    const previous = products.find((row) => asString(row.id) === productId);
    if (!previous) return;
    setError(null);
    paintThenSync(
      () =>
        setProducts((rows) =>
          rows.map((row) => (asString(row.id) === productId ? { ...row, ...patch } : row)),
        ),
      request,
      () =>
        setProducts((rows) =>
          rows.map((row) => (asString(row.id) === productId ? previous : row)),
        ),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  function setAvailability(product: Record<string, unknown>, isAvailable: boolean) {
    if ((product.isAvailable !== false) === isAvailable) return;
    const productId = asString(product.id);
    patchProduct(productId, { isAvailable }, () =>
      updateProductAvailability(productId, isAvailable),
    );
  }

  function savePrice(product: Record<string, unknown>, priceMinor: number) {
    const productId = asString(product.id);
    const patch: Record<string, unknown> = { priceMinor };
    const body: Record<string, unknown> = { priceMinor };
    const mrpMinor = asNumber(product.mrpMinor, priceMinor);
    if (mrpMinor < priceMinor) {
      patch.mrpMinor = priceMinor;
      body.mrpMinor = priceMinor;
    }
    patchProduct(productId, patch, () => updateProduct(productId, body));
  }

  function addSection() {
    const name = sectionName.trim();
    if (!name) return;
    const tempId = `local-${Date.now().toString(36)}`;
    setSectionName("");
    setError(null);
    setSections((rows) => [...rows, { id: tempId, name }]);
    void createCatalogSection(name)
      .then(() => load())
      .catch((err) => {
        setSections((rows) => rows.filter((row) => asString(row.id) !== tempId));
        setSectionName(name);
        setError(getApiErrorMessage(err));
      });
  }

  function removeSection(sectionId: string) {
    const previous = sections;
    setError(null);
    paintThenSync(
      () => setSections((rows) => rows.filter((row) => asString(row.id) !== sectionId)),
      () => (sectionId.startsWith("local-") ? Promise.resolve() : deleteCatalogSection(sectionId)),
      () => setSections(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  function removeProduct(productId: string) {
    const previous = products;
    setError(null);
    paintThenSync(
      () => setProducts((rows) => rows.filter((row) => asString(row.id) !== productId)),
      () => deleteProduct(productId),
      () => setProducts(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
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
              onClick={addSection}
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
                  onClick={() => removeSection(asString(section.id))}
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
                  <th>Status</th>
                  <th>Section</th>
                  <th>Price</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {products.map((product) => {
                  const productId = asString(product.id);
                  const name = asString(product.name || product.title);
                  const section = asString(product.catalogSectionName);
                  const available = product.isAvailable !== false;
                  const priceMinor = asNumber(product.priceMinor);
                  return (
                    <tr key={productId}>
                      <td>
                        <div className="catalog-product-name-cell">
                          <MediaThumb
                            className="catalog-product-thumb"
                            fallback="initials"
                            fallbackStyle={{
                              background: productGradient(productId || name),
                            }}
                            imageUrl={asString(product.imageUrl) || null}
                            initials={productInitials(name)}
                          />
                          <span>{name}</span>
                        </div>
                      </td>
                      <td>
                        <CatalogStatusMenu
                          available={available}
                          name={name}
                          onChange={(next) => setAvailability(product, next)}
                        />
                      </td>
                      <td>{section || "—"}</td>
                      <td>
                        <label className="catalog-price-field">
                          <span aria-hidden>₹</span>
                          <input
                            aria-label={`Price for ${name}`}
                            className="catalog-inline-input"
                            defaultValue={(priceMinor / 100).toFixed(2)}
                            inputMode="decimal"
                            key={`${productId}:${priceMinor}`}
                            onBlur={(event) => {
                              const next = rupeesToMinor(event.target.value);
                              if (next == null || next === priceMinor) {
                                event.target.value = (priceMinor / 100).toFixed(2);
                                return;
                              }
                              savePrice(product, next);
                            }}
                            onKeyDown={(event) => {
                              if (event.key === "Enter") {
                                event.currentTarget.blur();
                              }
                            }}
                            type="text"
                          />
                        </label>
                      </td>
                      <td className="actions-cell">
                        <CatalogProductActions
                          onDelete={() => removeProduct(productId)}
                          productId={productId}
                        />
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}
