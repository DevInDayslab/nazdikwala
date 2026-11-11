"use client";

import { FormEvent, useEffect, useState } from "react";

import { CatalogItemPhotoPicker } from "@/features/catalog/catalog-item-photo-picker";
import { useParams, useRouter } from "next/navigation";

import {
  asNumber,
  asString,
  ErrorState,
  PageHeader,
  Panel,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { uploadImageFile } from "@/lib/media";
import {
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

function defaultRequiresPreparation(categorySlug: string) {
  if (!categorySlug) return true;
  return FOOD_CATEGORY_SLUGS.has(categorySlug);
}

export function CatalogForm({ mode }: { mode: "create" | "edit" }) {
  const router = useRouter();
  const params = useParams<{ id?: string }>();
  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [price, setPrice] = useState("");
  const [mrp, setMrp] = useState("");
  const [sectionName, setSectionName] = useState("");
  const [masterQuery, setMasterQuery] = useState("");
  const [masterId, setMasterId] = useState("");
  const [hits, setHits] = useState<Array<Record<string, unknown>>>([]);
  const [image, setImage] = useState<File | null>(null);
  const [imagePreview, setImagePreview] = useState<string | null>(null);
  const [existingImageUrl, setExistingImageUrl] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [asService, setAsService] = useState(false);
  const [requiresPreparation, setRequiresPreparation] = useState(true);

  useEffect(() => {
    void (async () => {
      try {
        const profile = await fetchMyVendor();
        if (!profile) return;
        const slug = asString((profile as { categorySlug?: string }).categorySlug);
        setRequiresPreparation(defaultRequiresPreparation(slug));
      } catch {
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
      setSectionName(asString(current.catalogSectionName || current.categoryName));
      setMasterId(asString(current.masterProductId));
      setRequiresPreparation(
        (current.requiresPreparation as boolean | undefined) ?? true,
      );
      const savedImage = asString(current.imageUrl);
      setExistingImageUrl(savedImage || null);
    })();
  }, [mode, params.id]);

  useEffect(() => {
    if (!image) {
      setImagePreview(null);
      return;
    }
    const url = URL.createObjectURL(image);
    setImagePreview(url);
    return () => URL.revokeObjectURL(url);
  }, [image]);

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
      let nextImageUrl: string | undefined;
      if (image) {
        const uploaded = await uploadImageFile(image, "product_image");
        nextImageUrl = uploaded.url;
        try {
          const enhanced = await enhanceVendorMedia(uploaded.assetId, "product");
          if (typeof enhanced.url === "string") nextImageUrl = enhanced.url;
        } catch {
          // Keep the original upload if enhance is unavailable.
        }
      }
      const body: Record<string, unknown> = {
        name,
        description: description || undefined,
        priceMinor,
        mrpMinor,
        isAvailable: true,
        sectionName: sectionName || undefined,
        masterProductId: masterId || undefined,
        requiresPreparation,
      };
      if (nextImageUrl) {
        body.imageUrl = nextImageUrl;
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
      router.replace("/catalog");
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <PageHeader
        title={mode === "create" ? "Add catalog item" : "Edit item"}
        description="Uses the same product and master-catalog APIs as the vendor app."
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        <form className="login-form" onSubmit={onSubmit}>
          <CatalogItemPhotoPicker
            existingImageUrl={existingImageUrl}
            onPick={setImage}
            previewUrl={imagePreview}
          />
          <label className="field">
            <span>Name</span>
            <input onChange={(event) => setName(event.target.value)} required value={name} />
          </label>
          <label className="field">
            <span>Description</span>
            <textarea onChange={(event) => setDescription(event.target.value)} value={description} />
          </label>
          <label className="field">
            <span>Selling price (₹)</span>
            <input onChange={(event) => setPrice(event.target.value)} required value={price} />
          </label>
          <label className="field">
            <span>MRP (₹)</span>
            <input onChange={(event) => setMrp(event.target.value)} value={mrp} />
          </label>
          <label className="field">
            <span>Section</span>
            <input onChange={(event) => setSectionName(event.target.value)} value={sectionName} />
          </label>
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
            <label className="field">
              <span>
                <input
                  checked={requiresPreparation}
                  onChange={(event) => setRequiresPreparation(event.target.checked)}
                  type="checkbox"
                />{" "}
                Requires preparation before delivery
              </span>
            </label>
          ) : null}
          {mode === "create" ? (
            <label className="field">
              <span>
                <input checked={asService} onChange={(event) => setAsService(event.target.checked)} type="checkbox" />{" "}
                Save as service instead of product
              </span>
            </label>
          ) : null}
          <button className="primary-button" disabled={busy} type="submit">
            {busy ? "Saving…" : "Save"}
          </button>
        </form>
      </Panel>
    </>
  );
}
