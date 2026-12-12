"use client";

import { FormEvent, useCallback, useEffect, useId, useState } from "react";

import { ConfirmDialog } from "@/components/vendor/confirm-dialog";
import { ImageCropDialog } from "@/components/vendor/image-crop-dialog";
import { CatalogAddSectionDialog } from "@/features/catalog/catalog-add-section-dialog";
import {
  CatalogItemPhotoPicker,
  MAX_PRODUCT_PHOTOS,
  type ProductPhoto,
} from "@/features/catalog/catalog-item-photo-picker";
import { CATALOG_PRODUCT_CROP } from "@/features/catalog/catalog-product-crop-spec";
import { sortCatalogSections } from "@/features/catalog/catalog-section-sort";
import {
  CatalogSectionMenu,
  type CatalogSectionOption,
} from "@/features/catalog/catalog-section-menu";
import { useParams, useRouter } from "next/navigation";

import {
  asNumber,
  asString,
  ErrorState,
  PageHeader,
  Panel,
  ToggleSwitch,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { uploadImageFile } from "@/lib/media";
import {
  createCatalogSection,
  createProduct,
  createService,
  enhanceVendorMedia,
  fetchMyVendor,
  listMasterProducts,
  listProducts,
  searchMasterProducts,
  updateProduct,
} from "@/lib/vendor-api";

const FOOD_CATEGORY_SLUGS = new Set([
  "restaurant-food",
  "cafe-beverages",
  "bakery-sweets",
]);

function prepDefaultForCategory(categorySlug: string) {
  if (!categorySlug) return true;
  return FOOD_CATEGORY_SLUGS.has(categorySlug);
}

function sectionNameKey(name: string) {
  return name.trim().toLowerCase();
}

type CatalogFormSnapshot = {
  name: string;
  description: string;
  price: string;
  mrp: string;
  sectionId: string;
  masterId: string;
  masterQuery: string;
  requiresPreparation: boolean;
  asService: boolean;
};

function serializeCatalogFormSnapshot(snapshot: CatalogFormSnapshot) {
  return JSON.stringify(snapshot);
}

type CatalogFormProps = {
  mode: "create" | "edit";
  variant?: "page" | "dialog";
  onClose?: () => void;
  onSaved?: () => void;
  onSectionsChanged?: () => void;
};

function CatalogPrefRow({
  checked,
  description,
  disabled,
  label,
  onChange,
}: {
  checked: boolean;
  description: string;
  disabled?: boolean;
  label: string;
  onChange: (next: boolean) => void;
}) {
  return (
    <div className="pref-row">
      <div className="pref-row-copy">
        <p className="pref-row-label">{label}</p>
        <p className="muted small">{description}</p>
      </div>
      <ToggleSwitch
        checked={checked}
        disabled={disabled}
        label={label}
        onChange={onChange}
      />
    </div>
  );
}

export function CatalogForm({
  mode,
  variant = "page",
  onClose,
  onSaved,
  onSectionsChanged,
}: CatalogFormProps) {
  const titleId = useId();
  const router = useRouter();
  const params = useParams<{ id?: string }>();
  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [price, setPrice] = useState("");
  const [mrp, setMrp] = useState("");
  const [sectionId, setSectionId] = useState("");
  const [sections, setSections] = useState<CatalogSectionOption[]>([]);
  const [sectionDialogOpen, setSectionDialogOpen] = useState(false);
  const [masterQuery, setMasterQuery] = useState("");
  const [masterId, setMasterId] = useState("");
  const [hits, setHits] = useState<Array<Record<string, unknown>>>([]);
  const [photos, setPhotos] = useState<ProductPhoto[]>([]);
  const [photosChanged, setPhotosChanged] = useState(false);
  const [cropSrc, setCropSrc] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [asService, setAsService] = useState(false);
  const [requiresPreparation, setRequiresPreparation] = useState(true);
  const [categoryPrepDefault, setCategoryPrepDefault] = useState(true);
  const [editBaseline, setEditBaseline] = useState<string | null>(null);
  const [discardConfirmOpen, setDiscardConfirmOpen] = useState(false);

  const formSnapshot = useCallback(
    (): CatalogFormSnapshot => ({
      name,
      description,
      price,
      mrp,
      sectionId,
      masterId,
      masterQuery,
      requiresPreparation,
      asService,
    }),
    [
      asService,
      description,
      masterId,
      masterQuery,
      mrp,
      name,
      price,
      requiresPreparation,
      sectionId,
    ],
  );

  const isDirty = useCallback(() => {
    if (photosChanged) return true;
    const current = formSnapshot();
    if (mode === "edit" && editBaseline !== null) {
      return serializeCatalogFormSnapshot(current) !== editBaseline;
    }
    if (
      current.name.trim() ||
      current.description.trim() ||
      current.price.trim() ||
      current.mrp.trim()
    ) {
      return true;
    }
    if (current.sectionId || current.masterId || current.masterQuery.trim()) {
      return true;
    }
    if (current.asService) return true;
    return current.requiresPreparation !== categoryPrepDefault;
  }, [categoryPrepDefault, editBaseline, formSnapshot, mode, photosChanged]);

  const attemptClose = useCallback(() => {
    if (!onClose) return;
    if (isDirty()) {
      setDiscardConfirmOpen(true);
      return;
    }
    onClose();
  }, [isDirty, onClose]);

  useEffect(() => {
    if (variant !== "dialog" || !onClose) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key !== "Escape") return;
      if (discardConfirmOpen || sectionDialogOpen || cropSrc) return;
      attemptClose();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [attemptClose, cropSrc, discardConfirmOpen, onClose, sectionDialogOpen, variant]);

  const loadSections = () => {
    void (async () => {
      try {
        const result = await listProducts();
        const rows = sortCatalogSections(result.sections ?? []);
        setSections(
          rows
            .map((row) => ({
              id: asString(row.id),
              name: asString(row.name),
            }))
            .filter((row) => row.id && row.name && !row.id.startsWith("local-")),
        );
      } catch {
        setSections([]);
      }
    })();
  };

  useEffect(() => {
    loadSections();
  }, []);

  useEffect(() => {
    void (async () => {
      try {
        const profile = await fetchMyVendor();
        if (!profile) return;
        const slug = asString((profile as { categorySlug?: string }).categorySlug);
        const prepDefault = prepDefaultForCategory(slug);
        setCategoryPrepDefault(prepDefault);
        setRequiresPreparation(prepDefault);
      } catch {
        setCategoryPrepDefault(true);
        setRequiresPreparation(true);
      }
    })();
  }, []);

  useEffect(() => {
    if (mode !== "edit" || !params.id) return;
    void (async () => {
      const result = await listProducts();
      const current = (result.data ?? []).find((item) => asString(item.id) === params.id);
      if (!current) return;
      setName(asString(current.name || current.title));
      setDescription(asString(current.description));
      setPrice(String(asNumber(current.priceMinor) / 100));
      setMrp(String(asNumber(current.mrpMinor, asNumber(current.priceMinor)) / 100));
      setSectionId(asString(current.catalogSectionId));
      setMasterId(asString(current.masterProductId));
      setRequiresPreparation(
        (current.requiresPreparation as boolean | undefined) ?? true,
      );
      const gallery = Array.isArray(current.galleryImageUrls)
        ? current.galleryImageUrls.map((url) => asString(url)).filter(Boolean)
        : [];
      const saved = gallery.length > 0 ? gallery : [asString(current.imageUrl)].filter(Boolean);
      setPhotos(saved.map((url) => ({ url })));
      setEditBaseline(
        serializeCatalogFormSnapshot({
          name: asString(current.name || current.title),
          description: asString(current.description),
          price: String(asNumber(current.priceMinor) / 100),
          mrp: String(asNumber(current.mrpMinor, asNumber(current.priceMinor)) / 100),
          sectionId: asString(current.catalogSectionId),
          masterId: asString(current.masterProductId),
          masterQuery: "",
          requiresPreparation:
            (current.requiresPreparation as boolean | undefined) ?? true,
          asService: false,
        }),
      );
    })();
  }, [mode, params.id]);

  function pickProductImage(file: File | null) {
    if (!file) return;
    setCropSrc((current) => {
      if (current) URL.revokeObjectURL(current);
      return URL.createObjectURL(file);
    });
  }

  function applyProductCrop(file: File) {
    setCropSrc((current) => {
      if (current) URL.revokeObjectURL(current);
      return null;
    });
    setPhotos((current) =>
      current.length >= MAX_PRODUCT_PHOTOS
        ? current
        : [...current, { url: URL.createObjectURL(file), file }],
    );
    setPhotosChanged(true);
  }

  function removePhoto(index: number) {
    const photo = photos[index];
    if (photo?.file) URL.revokeObjectURL(photo.url);
    setPhotos((current) => current.filter((_, i) => i !== index));
    setPhotosChanged(true);
  }

  function cancelProductCrop() {
    setCropSrc((current) => {
      if (current) URL.revokeObjectURL(current);
      return null;
    });
  }

  function addSection(payload: { name: string; imageFile: File | null }) {
    const trimmed = payload.name.trim();
    if (!trimmed) return;
    const existing = sections.find(
      (row) => sectionNameKey(row.name) === sectionNameKey(trimmed),
    );
    if (existing) {
      setSectionId(existing.id);
      setSectionDialogOpen(false);
      return;
    }
    setSectionDialogOpen(false);
    setError(null);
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
        setSections((rows) => [...rows, { id: realId, name: savedName }]);
        setSectionId(realId);
        onSectionsChanged?.();
      } catch (err) {
        setError(getApiErrorMessage(err));
      }
    })();
  }

  async function searchMaster() {
    const result = masterQuery.trim()
      ? await searchMasterProducts(masterQuery.trim())
      : await listMasterProducts("grocery-kirana", masterQuery);
    setHits(result.data ?? []);
  }

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const priceMinor = Math.round(Number(price) * 100);
      const mrpMinor = Math.round(Number(mrp || price) * 100);
      const photoUrls: string[] = [];
      if (photosChanged) {
        for (const photo of photos) {
          if (!photo.file) {
            photoUrls.push(photo.url);
            continue;
          }
          const uploaded = await uploadImageFile(photo.file, "product_image");
          let url = uploaded.url;
          try {
            const enhanced = await enhanceVendorMedia(uploaded.assetId, "product");
            if (typeof enhanced.url === "string") url = enhanced.url;
          } catch {
            // Keep the original upload if enhance is unavailable.
          }
          photoUrls.push(url);
        }
      }
      const body: Record<string, unknown> = {
        name,
        description: description || undefined,
        priceMinor,
        mrpMinor,
        isAvailable: true,
        catalogSectionId: sectionId || undefined,
        masterProductId: masterId || undefined,
        requiresPreparation,
      };
      // Removing every photo is not supported by the API, so nothing is sent.
      if (photoUrls.length > 0) {
        body.imageUrl = photoUrls[0];
        body.galleryImageUrls = photoUrls;
      }
      if (asService && mode === "create") {
        await createService({
          name,
          description: description || undefined,
          priceMinor,
        });
      } else if (mode === "create") {
        await createProduct(body);
      } else if (params.id) {
        await updateProduct(params.id, body);
      }
      if (variant === "dialog") {
        onSaved?.();
        onClose?.();
      } else {
        router.replace("/catalog");
      }
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  const form = (
    <form className="login-form" onSubmit={onSubmit}>
      <CatalogItemPhotoPicker
        onPick={pickProductImage}
        onRemove={removePhoto}
        photos={photos}
      />
      <label className="field">
        <span>Name</span>
        <input onChange={(event) => setName(event.target.value)} required value={name} />
      </label>
      <label className="field">
        <span>Description</span>
        <textarea onChange={(event) => setDescription(event.target.value)} value={description} />
      </label>
      <div className="catalog-form-price-row">
        <label className="field">
          <span>MRP (₹)</span>
          <input onChange={(event) => setMrp(event.target.value)} value={mrp} />
        </label>
        <label className="field">
          <span>Selling price (₹)</span>
          <input onChange={(event) => setPrice(event.target.value)} required value={price} />
        </label>
      </div>
      <div className="field">
        <span>Section</span>
        <div className="catalog-form-section-row">
          <CatalogSectionMenu
            emptyLabel="Select section"
            layout="field"
            onChange={(id) => setSectionId(id ?? "")}
            productName={name.trim() || (mode === "create" ? "new catalog item" : "catalog item")}
            sectionId={sectionId || null}
            sectionName={sections.find((row) => row.id === sectionId)?.name ?? ""}
            sections={sections}
          />
          <button
            className="secondary-button"
            onClick={() => setSectionDialogOpen(true)}
            type="button"
          >
            Add section
          </button>
        </div>
      </div>
      <label className="field">
        <span>Search master catalog</span>
        <input onChange={(event) => setMasterQuery(event.target.value)} value={masterQuery} />
      </label>
      <button className="secondary-button" onClick={() => void searchMaster()} type="button">
        Search master products
      </button>
      {hits.length > 0 ? (
        <select onChange={(event) => setMasterId(event.target.value)} value={masterId}>
          <option value="">Custom item</option>
          {hits.map((hit) => (
            <option key={asString(hit.id)} value={asString(hit.id)}>
              {asString(hit.name)}
            </option>
          ))}
        </select>
      ) : null}
      {!asService ? (
        <CatalogPrefRow
          checked={requiresPreparation}
          description="Turn off for ready-to-ship items like packaged goods or electronics."
          label="Requires preparation before delivery"
          onChange={setRequiresPreparation}
        />
      ) : null}
      {mode === "create" ? (
        <CatalogPrefRow
          checked={asService}
          description="List this as a bookable service instead of a deliverable product (service vendors only)."
          label="Save as service instead of product"
          onChange={setAsService}
        />
      ) : null}
      {variant === "dialog" ? (
        <div className="modal-actions confirm-dialog-actions catalog-add-item-dialog-actions">
          <button
            className="secondary-button"
            disabled={busy}
            onClick={attemptClose}
            type="button"
          >
            Cancel
          </button>
          <button className="primary-button" disabled={busy} type="submit">
            {busy ? "Saving…" : "Save"}
          </button>
        </div>
      ) : (
        <button className="primary-button" disabled={busy} type="submit">
          {busy ? "Saving…" : "Save"}
        </button>
      )}
    </form>
  );

  return (
    <>
      <CatalogAddSectionDialog
        elevated={variant === "dialog"}
        onCancel={() => setSectionDialogOpen(false)}
        onSubmit={addSection}
        open={sectionDialogOpen}
      />
      <ImageCropDialog
        busy={busy}
        imageSrc={cropSrc}
        onCancel={cancelProductCrop}
        onConfirm={applyProductCrop}
        open={Boolean(cropSrc)}
        spec={CATALOG_PRODUCT_CROP}
      />
      <ConfirmDialog
        cancelLabel="Keep editing"
        confirmLabel="Discard"
        danger
        description="Anything you entered for this item will be lost."
        elevated={variant === "dialog"}
        onCancel={() => setDiscardConfirmOpen(false)}
        onConfirm={() => {
          setDiscardConfirmOpen(false);
          onClose?.();
        }}
        open={discardConfirmOpen}
        title="Discard unsaved changes?"
      />
      {variant === "dialog" ? (
        <div className="modal-backdrop" onClick={attemptClose} role="presentation">
          <div
            aria-labelledby={titleId}
            aria-modal="true"
            className="modal-card catalog-add-item-dialog"
            onClick={(event) => event.stopPropagation()}
            role="dialog"
          >
            <h2 id={titleId}>{mode === "create" ? "Add catalog item" : "Edit item"}</h2>
            <p className="catalog-add-item-dialog-desc">
              Uses the same product and master-catalog APIs as the vendor app.
            </p>
            {error ? <ErrorState message={error} /> : null}
            {form}
          </div>
        </div>
      ) : (
        <>
          <PageHeader
            title={mode === "create" ? "Add catalog item" : "Edit item"}
            description="Uses the same product and master-catalog APIs as the vendor app."
          />
          {error ? <ErrorState message={error} /> : null}
          <Panel>{form}</Panel>
        </>
      )}
    </>
  );
}
