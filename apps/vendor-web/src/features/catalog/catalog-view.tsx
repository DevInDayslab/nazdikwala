"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";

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
import { CatalogAddItemDialog } from "@/features/catalog/catalog-add-item-dialog";
import { CatalogAddSectionDialog } from "@/features/catalog/catalog-add-section-dialog";
import { CatalogProductActions } from "@/features/catalog/catalog-product-actions";
import { CatalogSectionBoard } from "@/features/catalog/catalog-section-board";
import { CatalogSectionMenu } from "@/features/catalog/catalog-section-menu";
import { sortCatalogSections } from "@/features/catalog/catalog-section-sort";
import { CatalogStatusMenu } from "@/features/catalog/catalog-status-menu";
import {
  productGradient,
  productInitials,
  rupeesToMinor,
} from "@/features/catalog/catalog-row";
import { ImageCropDialog } from "@/components/vendor/image-crop-dialog";
import { CATALOG_SECTION_CROP } from "@/features/catalog/catalog-section-crop-spec";
import { uploadImageFile } from "@/lib/media";
import {
  createCatalogSection,
  deleteCatalogSection,
  deleteProduct,
  listProducts,
  reorderCatalogSections,
  updateCatalogSection,
  updateProduct,
  updateProductAvailability,
} from "@/lib/vendor-api";

function sectionNameKey(name: string) {
  return name.trim().toLowerCase();
}

export function CatalogView() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [sections, setSections] = useState<Array<Record<string, unknown>>>([]);
  const [itemDialogOpen, setItemDialogOpen] = useState(false);
  const [sectionDialogOpen, setSectionDialogOpen] = useState(false);
  const [sectionCrop, setSectionCrop] = useState<{
    sectionId: string;
    src: string;
  } | null>(null);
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

  useEffect(() => {
    if (searchParams.get("add") !== "item") return;
    setItemDialogOpen(true);
    router.replace("/catalog", { scroll: false });
  }, [router, searchParams]);

  const sortedSections = useMemo(() => sortCatalogSections(sections), [sections]);

  const sectionOptions = useMemo(
    () =>
      sortedSections
        .map((row) => ({
          id: asString(row.id),
          name: asString(row.name),
        }))
        .filter((row) => row.id && row.name && !row.id.startsWith("local-")),
    [sortedSections],
  );

  const sectionCards = useMemo(
    () =>
      sortedSections.map((row) => ({
        id: asString(row.id),
        name: asString(row.name),
        imageUrl: asString(row.imageUrl) || null,
        sortOrder: asNumber(row.sortOrder, 0),
      })),
    [sortedSections],
  );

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

  function setProductSection(
    product: Record<string, unknown>,
    nextSectionId: string | null,
  ) {
    const productId = asString(product.id);
    const currentId = asString(product.catalogSectionId) || null;
    if (currentId === nextSectionId) return;
    const match = nextSectionId
      ? sectionOptions.find((row) => row.id === nextSectionId)
      : null;
    const patch: Record<string, unknown> = {
      catalogSectionId: nextSectionId,
      catalogSectionName: match?.name ?? null,
    };
    patchProduct(productId, patch, () =>
      updateProduct(productId, { catalogSectionId: nextSectionId }),
    );
  }

  function addSection(payload: { name: string; imageFile: File | null }) {
    const trimmed = payload.name.trim();
    if (!trimmed) return;
    if (
      sections.some(
        (row) => sectionNameKey(asString(row.name)) === sectionNameKey(trimmed),
      )
    ) {
      setSectionDialogOpen(false);
      return;
    }
    const tempId = `local-${Date.now().toString(36)}`;
    const previewUrl = payload.imageFile ? URL.createObjectURL(payload.imageFile) : null;
    setError(null);
    setSectionDialogOpen(false);
    setSections((rows) => [
      ...rows,
      {
        id: tempId,
        name: trimmed,
        imageUrl: previewUrl,
        sortOrder: rows.length,
      },
    ]);
    void (async () => {
      try {
        let imageUrl: string | undefined;
        if (payload.imageFile) {
          const uploaded = await uploadImageFile(payload.imageFile, "product_image");
          imageUrl = uploaded.storagePath;
        }
        const saved = await createCatalogSection(trimmed, imageUrl);
        const realId = asString(saved.id);
        const savedName = asString(saved.name) || trimmed;
        if (!realId) return;
        setSections((rows) =>
          rows.map((row) =>
            asString(row.id) === tempId ? { ...saved, id: realId, name: savedName } : row,
          ),
        );
      } catch (err) {
        setSections((rows) => rows.filter((row) => asString(row.id) !== tempId));
        setError(getApiErrorMessage(err));
      } finally {
        if (previewUrl) URL.revokeObjectURL(previewUrl);
      }
    })();
  }

  function reorderSections(orderedIds: string[]) {
    const previous = sections;
    const byId = new Map(sections.map((row) => [asString(row.id), row]));
    const serverIds = orderedIds.filter((id) => !id.startsWith("local-"));
    const allServerIds = sections
      .map((row) => asString(row.id))
      .filter((id) => id && !id.startsWith("local-"));
    const canSync =
      serverIds.length === allServerIds.length &&
      serverIds.every((id) => allServerIds.includes(id));

    setError(null);
    paintThenSync(
      () =>
        setSections(
          orderedIds.map((id, index) => {
            const row = byId.get(id);
            return row ? { ...row, sortOrder: index } : row;
          }).filter(Boolean) as Array<Record<string, unknown>>,
        ),
      () => (canSync ? reorderCatalogSections(serverIds) : Promise.resolve()),
      () => setSections(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  function beginSectionImageCrop(sectionId: string, file: File) {
    if (sectionId.startsWith("local-")) return;
    const src = URL.createObjectURL(file);
    setSectionCrop({ sectionId, src });
  }

  function cancelSectionImageCrop() {
    setSectionCrop((current) => {
      if (current) URL.revokeObjectURL(current.src);
      return null;
    });
  }

  function confirmSectionImageCrop(file: File) {
    const target = sectionCrop;
    cancelSectionImageCrop();
    if (target) changeSectionImage(target.sectionId, file);
  }

  function changeSectionImage(sectionId: string, file: File) {
    if (sectionId.startsWith("local-")) return;
    const previous = sections;
    const previewUrl = URL.createObjectURL(file);
    setError(null);
    setSections((rows) =>
      rows.map((row) =>
        asString(row.id) === sectionId ? { ...row, imageUrl: previewUrl } : row,
      ),
    );
    void uploadImageFile(file, "product_image")
      .then((uploaded) =>
        paintThenSync(
          () =>
            setSections((rows) =>
              rows.map((row) =>
                asString(row.id) === sectionId
                  ? { ...row, imageUrl: uploaded.storagePath }
                  : row,
              ),
            ),
          () => updateCatalogSection(sectionId, { imageUrl: uploaded.storagePath }),
          () => setSections(previous),
          (err) => setError(getApiErrorMessage(err)),
        ),
      )
      .catch((err) => {
        setSections(previous);
        setError(getApiErrorMessage(err));
      })
      .finally(() => URL.revokeObjectURL(previewUrl));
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
    <div className="catalog-page">
      <PageHeader
        title="Catalog"
        description="Products, sections, and availability."
        action={
          <button
            className="primary-button small"
            onClick={() => setItemDialogOpen(true)}
            type="button"
          >
            Add item
          </button>
        }
      />
      {error ? <ErrorState message={error} /> : null}
      <ImageCropDialog
        imageSrc={sectionCrop?.src ?? null}
        onCancel={cancelSectionImageCrop}
        onConfirm={confirmSectionImageCrop}
        open={Boolean(sectionCrop)}
        spec={CATALOG_SECTION_CROP}
      />
      <CatalogAddItemDialog
        onClose={() => setItemDialogOpen(false)}
        onCreated={() => void load()}
        onSectionsChanged={() => void load()}
        open={itemDialogOpen}
      />
      <CatalogAddSectionDialog
        onCancel={() => setSectionDialogOpen(false)}
        onSubmit={addSection}
        open={sectionDialogOpen}
      />
      <Panel
        action={
          <button
            className="secondary-button small"
            onClick={() => setSectionDialogOpen(true)}
            type="button"
          >
            Add section
          </button>
        }
        className="panel--catalog-sections"
        title="Sections"
      >
        {sectionCards.length === 0 ? (
          <EmptyState label="No sections yet." />
        ) : (
          <CatalogSectionBoard
            onImageChange={beginSectionImageCrop}
            onRemove={removeSection}
            onReorder={reorderSections}
            sections={sectionCards}
          />
        )}
      </Panel>
      <Panel className="panel--catalog-products" title="Products">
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
                  const sectionId = asString(product.catalogSectionId) || null;
                  const sectionName = asString(product.catalogSectionName);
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
                      <td>
                        <CatalogSectionMenu
                          onChange={(next) => setProductSection(product, next)}
                          productName={name}
                          sectionId={sectionId}
                          sectionName={sectionName}
                          sections={sectionOptions}
                        />
                      </td>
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
    </div>
  );
}
