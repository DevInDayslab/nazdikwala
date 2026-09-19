"use client";

import { useEffect, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";

import {
  createCategory,
  createMasterProduct,
  deleteCatalogueImage,
  deleteCategory,
  deleteMasterProduct,
  fetchCategories,
  fetchCustomListings,
  fetchMasterProducts,
  reviewCustomListing,
  updateCategory,
  updateMasterProduct,
  uploadCatalogueImage,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import { AdminDialog } from "@/components/admin/dialog";
import { ImageDropzone } from "@/components/admin/image-dropzone";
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
const CATEGORY_PRODUCT_LIMIT = 100;
type CatalogueTab = "categories" | "master" | "listings";

function parseTab(value: string | null): CatalogueTab {
  if (value === "master" || value === "listings" || value === "categories") {
    return value;
  }
  if (value === "requests") return "listings";
  return "categories";
}

function rupeesToMinor(value: string) {
  const trimmed = value.trim();
  if (!trimmed) return null;
  const rupees = Number(trimmed);
  if (!Number.isFinite(rupees) || rupees < 0) return null;
  return Math.round(rupees * 100);
}

function minorToRupeesInput(minor: unknown) {
  if (typeof minor !== "number" || !Number.isFinite(minor)) return "";
  return String(minor / 100);
}

function formatRupees(mrpMinor: number) {
  return `₹${(mrpMinor / 100).toFixed(mrpMinor % 100 === 0 ? 0 : 2)}`;
}

function CatalogueThumb({ url }: { url: string | null | undefined }) {
  const imageUrl = resolveMediaUrl(url ?? null);
  if (!imageUrl) return "—";
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img
      alt=""
      src={imageUrl}
      style={{ width: 40, height: 40, objectFit: "cover", borderRadius: 8 }}
    />
  );
}

export default function CataloguePage() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const tab = parseTab(searchParams.get("tab"));
  const categorySlug = searchParams.get("category");
  const [categories, setCategories] = useState<Array<Record<string, unknown>>>([]);
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [listings, setListings] = useState<Array<Record<string, unknown>>>([]);
  const [listingKind, setListingKind] = useState<"product" | "service">(
    "product",
  );
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [vendorKindFilter, setVendorKindFilter] = useState<
    "" | "SHOP" | "SERVICE_PROVIDER"
  >("");
  const [categoryForm, setCategoryForm] = useState({
    name: "",
  });
  const [editingCategory, setEditingCategory] = useState<Record<
    string,
    unknown
  > | null>(null);
  const [editingProduct, setEditingProduct] = useState<Record<
    string,
    unknown
  > | null>(null);
  const [sessionUploadUrl, setSessionUploadUrl] = useState<string | null>(null);

  function openCategoryEditor(category: Record<string, unknown>) {
    setEditingProduct(null);
    setSessionUploadUrl(null);
    setEditingCategory(category);
  }

  function openProductEditor(product: Record<string, unknown>) {
    setEditingCategory(null);
    setSessionUploadUrl(null);
    setEditingProduct({
      ...product,
      suggestedMrpRupees: minorToRupeesInput(product.suggestedMrpMinor),
    });
  }

  function openCreateProduct() {
    setEditingCategory(null);
    setSessionUploadUrl(null);
    setEditingProduct({
      name: "",
      brand: "",
      section: "",
      kind: "product",
      suggestedMrpRupees: "",
      quantityLabel: "",
      isVeg: false,
      description: "",
      imageUrl: "",
      isActive: true,
    });
  }

  function discardEdit() {
    const uploaded = sessionUploadUrl;
    setSessionUploadUrl(null);
    setEditingCategory(null);
    setEditingProduct(null);
    if (uploaded) void deleteCatalogueImage(uploaded);
  }

  function replaceCatalogueParams(mutate: (params: URLSearchParams) => void) {
    setOffset(0);
    const params = new URLSearchParams(searchParams.toString());
    mutate(params);
    const query = params.toString();
    router.replace(query ? `/admin/catalogue?${query}` : "/admin/catalogue", {
      scroll: false,
    });
  }

  function setTab(next: CatalogueTab) {
    replaceCatalogueParams((params) => {
      params.delete("category");
      if (next === "categories") {
        params.delete("tab");
      } else {
        params.set("tab", next);
      }
    });
  }

  function openCategory(slug: string) {
    replaceCatalogueParams((params) => {
      params.delete("tab");
      params.set("category", slug);
    });
  }

  function closeCategory() {
    replaceCatalogueParams((params) => {
      params.delete("category");
      params.delete("tab");
    });
  }

  async function load() {
    setLoading(true);
    setError(null);
    try {
      if (tab === "categories") {
        const result = await fetchCategories();
        setCategories(result.data);
        if (!categorySlug) {
          setTotal(result.data.length);
          return;
        }
        const productsResult = await fetchMasterProducts({
          categorySlug,
          limit: CATEGORY_PRODUCT_LIMIT,
          offset,
        });
        setProducts(productsResult.data);
        setTotal(productsResult.total);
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
      const result = await fetchCustomListings({
        limit: LIMIT,
        offset,
        kind: listingKind,
      });
      setListings(result.data);
      setTotal(result.total);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    setOffset(0);
  }, [tab, categorySlug]);

  useEffect(() => {
    void load();
  }, [tab, categorySlug, offset, search, listingKind]);

  async function handleReview(
    listingId: string,
    action: "clear" | "add_to_master",
  ) {
    setBusyId(listingId);
    setError(null);
    try {
      await reviewCustomListing(listingId, action, listingKind);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  async function handleCreateCategory() {
    const name = categoryForm.name.trim();
    if (!name) return;
    setBusyId("create-category");
    setError(null);
    try {
      await createCategory({
        name,
        vendorKind: vendorKindFilter || "SHOP",
      });
      setCategoryForm({ name: "" });
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  async function handleDeleteCategory(categoryId: string, name: string) {
    if (!window.confirm(`Delete category “${name}”? Master products in it will also be removed.`)) {
      return;
    }
    setBusyId(categoryId);
    setError(null);
    try {
      await deleteCategory(categoryId);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  async function handleDeleteProduct(productId: string, name: string) {
    if (!window.confirm(`Delete “${name}” from the master catalogue?`)) {
      return;
    }
    setBusyId(productId);
    setError(null);
    try {
      await deleteMasterProduct(productId);
      if (editingProduct?.id === productId) discardEdit();
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  async function handleSaveCategory() {
    if (!editingCategory) return;
    const name = String(editingCategory.name ?? "").trim();
    if (!name) return;
    setBusyId(editingCategory.id as string);
    setError(null);
    try {
      await updateCategory(editingCategory.id as string, {
        name,
        vendorKind: (editingCategory.vendorKind as "SHOP" | "SERVICE_PROVIDER") || "SHOP",
        icon: String(editingCategory.icon ?? "").trim() || null,
        imageUrl: String(editingCategory.imageUrl ?? "").trim() || null,
        isActive: Boolean(editingCategory.isActive),
      });
      setSessionUploadUrl(null);
      setEditingCategory(null);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  async function handleSaveProduct() {
    if (!editingProduct) return;
    const name = String(editingProduct.name ?? "").trim();
    if (!name) return;
    const productId = editingProduct.id as string | undefined;
    const creating = !productId;
    if (creating && !categorySlug) return;
    setBusyId(creating ? "create-product" : productId);
    setError(null);
    try {
      const body = {
        name,
        brand: String(editingProduct.brand ?? "").trim() || null,
        section: String(editingProduct.section ?? "").trim() || null,
        kind: (editingProduct.kind as "product" | "dish" | "service") || undefined,
        suggestedMrpMinor: rupeesToMinor(
          String(editingProduct.suggestedMrpRupees ?? ""),
        ),
        quantityLabel: String(editingProduct.quantityLabel ?? "").trim() || null,
        isVeg: Boolean(editingProduct.isVeg),
        description: String(editingProduct.description ?? "").trim() || null,
        imageUrl: String(editingProduct.imageUrl ?? "").trim() || null,
        isActive: Boolean(editingProduct.isActive),
      };
      if (creating) {
        if (!categorySlug) return;
        await createMasterProduct({ ...body, categorySlug });
      } else {
        await updateMasterProduct(productId, body);
      }
      setSessionUploadUrl(null);
      setEditingProduct(null);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  async function handleUpload(file: File, target: "category" | "product") {
    setBusyId("upload");
    setError(null);
    try {
      if (sessionUploadUrl) {
        await deleteCatalogueImage(sessionUploadUrl);
        setSessionUploadUrl(null);
      }
      const imageUrl = await uploadCatalogueImage(file);
      if (target === "category") {
        setSessionUploadUrl(imageUrl);
        setEditingCategory((current) =>
          current ? { ...current, imageUrl } : current,
        );
      } else {
        setSessionUploadUrl(imageUrl);
        setEditingProduct((current) =>
          current ? { ...current, imageUrl } : current,
        );
      }
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  function clearEditImage() {
    if (sessionUploadUrl) void deleteCatalogueImage(sessionUploadUrl);
    setSessionUploadUrl(null);
    if (editingProduct) {
      setEditingProduct({ ...editingProduct, imageUrl: "" });
    }
    if (editingCategory) {
      setEditingCategory({ ...editingCategory, imageUrl: "" });
    }
  }

  const selectedCategoryName =
    (categories.find((category) => category.slug === categorySlug)?.name as
      | string
      | undefined) ?? categorySlug;
  const visibleCategories = vendorKindFilter
    ? categories.filter((category) => category.vendorKind === vendorKindFilter)
    : categories;

  return (
    <>
      <PageHeader
        description="Master catalogues and custom listings flagged for optional review."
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
          className={tab === "listings" ? "tab-button active" : "tab-button"}
          onClick={() => setTab("listings")}
          type="button"
        >
          Custom listings
        </button>
      </div>

      <Panel>
        {tab === "categories" && !categorySlug ? (
          <div className="filters-row">
            <input
              placeholder="New category name"
              value={categoryForm.name}
              onChange={(e) =>
                setCategoryForm({ ...categoryForm, name: e.target.value })
              }
            />
            <select
              value={vendorKindFilter}
              onChange={(e) =>
                setVendorKindFilter(
                  e.target.value as "" | "SHOP" | "SERVICE_PROVIDER",
                )
              }
            >
              <option value="">All kinds</option>
              <option value="SHOP">SHOP</option>
              <option value="SERVICE_PROVIDER">SERVICE_PROVIDER</option>
            </select>
            <button
              className="primary-button small"
              disabled={!categoryForm.name.trim() || busyId === "create-category"}
              onClick={() => void handleCreateCategory()}
              type="button"
            >
              Add category
            </button>
          </div>
        ) : null}

        {tab === "categories" && categorySlug ? (
          <div className="filters-row">
            <button
              className="secondary-button small"
              onClick={closeCategory}
              type="button"
            >
              Back to categories
            </button>
            <p className="muted" style={{ margin: 0 }}>
              {selectedCategoryName} · {total} products
            </p>
            <button
              className="primary-button small"
              onClick={openCreateProduct}
              type="button"
            >
              Add product
            </button>
          </div>
        ) : null}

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

        {tab === "listings" ? (
          <div className="filters-row">
            <select
              value={listingKind}
              onChange={(e) => {
                setOffset(0);
                setListingKind(e.target.value as "product" | "service");
              }}
            >
              <option value="product">Products</option>
              <option value="service">Services</option>
            </select>
          </div>
        ) : null}

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}

        {editingCategory ? (
          <AdminDialog
            footer={
              <>
                <button
                  className="secondary-button small"
                  onClick={discardEdit}
                  type="button"
                >
                  Cancel
                </button>
                <button
                  className="primary-button small"
                  disabled={busyId === (editingCategory.id as string)}
                  onClick={() => void handleSaveCategory()}
                  type="button"
                >
                  Save category
                </button>
              </>
            }
            onClose={discardEdit}
            open
            title="Edit category"
          >
            <div className="admin-dialog-grid">
              <label className="field">
                <span>Name</span>
                <input
                  value={String(editingCategory.name ?? "")}
                  onChange={(e) =>
                    setEditingCategory({ ...editingCategory, name: e.target.value })
                  }
                />
              </label>
              <label className="field">
                <span>Vendor kind</span>
                <select
                  value={String(editingCategory.vendorKind ?? "SHOP")}
                  onChange={(e) =>
                    setEditingCategory({
                      ...editingCategory,
                      vendorKind: e.target.value,
                    })
                  }
                >
                  <option value="SHOP">SHOP</option>
                  <option value="SERVICE_PROVIDER">SERVICE_PROVIDER</option>
                </select>
              </label>
              <label className="field field-wide">
                <span>Icon</span>
                <input
                  value={String(editingCategory.icon ?? "")}
                  onChange={(e) =>
                    setEditingCategory({ ...editingCategory, icon: e.target.value })
                  }
                />
              </label>
              <div className="field field-wide">
                <span>Photo</span>
                <ImageDropzone
                  busy={busyId === "upload"}
                  onClear={clearEditImage}
                  onFile={(file) => void handleUpload(file, "category")}
                  url={editingCategory.imageUrl as string | null}
                />
              </div>
              <label className="muted admin-dialog-checks">
                <input
                  checked={Boolean(editingCategory.isActive)}
                  onChange={(e) =>
                    setEditingCategory({
                      ...editingCategory,
                      isActive: e.target.checked,
                    })
                  }
                  type="checkbox"
                />
                Active
              </label>
            </div>
          </AdminDialog>
        ) : null}

        {editingProduct ? (
          <AdminDialog
            footer={
              <>
                <button
                  className="secondary-button small"
                  onClick={discardEdit}
                  type="button"
                >
                  Cancel
                </button>
                <button
                  className="primary-button small"
                  disabled={
                    !String(editingProduct.name ?? "").trim() ||
                    busyId ===
                      ((editingProduct.id as string | undefined) ??
                        "create-product")
                  }
                  onClick={() => void handleSaveProduct()}
                  type="button"
                >
                  {editingProduct.id ? "Save product" : "Add product"}
                </button>
              </>
            }
            onClose={discardEdit}
            open
            title={editingProduct.id ? "Edit product" : "Add product"}
          >
            <div className="admin-dialog-grid">
              <label className="field">
                <span>Name</span>
                <input
                  value={String(editingProduct.name ?? "")}
                  onChange={(e) =>
                    setEditingProduct({ ...editingProduct, name: e.target.value })
                  }
                />
              </label>
              <label className="field">
                <span>Brand</span>
                <input
                  value={String(editingProduct.brand ?? "")}
                  onChange={(e) =>
                    setEditingProduct({ ...editingProduct, brand: e.target.value })
                  }
                />
              </label>
              <label className="field">
                <span>Section</span>
                <input
                  value={String(editingProduct.section ?? "")}
                  onChange={(e) =>
                    setEditingProduct({
                      ...editingProduct,
                      section: e.target.value,
                    })
                  }
                />
              </label>
              <label className="field">
                <span>Kind</span>
                <select
                  value={String(editingProduct.kind ?? "product")}
                  onChange={(e) =>
                    setEditingProduct({ ...editingProduct, kind: e.target.value })
                  }
                >
                  <option value="product">product</option>
                  <option value="dish">dish</option>
                  <option value="service">service</option>
                </select>
              </label>
              <label className="field">
                <span>MRP (₹)</span>
                <input
                  inputMode="decimal"
                  value={String(editingProduct.suggestedMrpRupees ?? "")}
                  onChange={(e) =>
                    setEditingProduct({
                      ...editingProduct,
                      suggestedMrpRupees: e.target.value,
                    })
                  }
                />
              </label>
              <label className="field">
                <span>Qty label</span>
                <input
                  value={String(editingProduct.quantityLabel ?? "")}
                  onChange={(e) =>
                    setEditingProduct({
                      ...editingProduct,
                      quantityLabel: e.target.value,
                    })
                  }
                />
              </label>
              <label className="field field-wide">
                <span>Description</span>
                <textarea
                  value={String(editingProduct.description ?? "")}
                  onChange={(e) =>
                    setEditingProduct({
                      ...editingProduct,
                      description: e.target.value,
                    })
                  }
                />
              </label>
              <div className="field field-wide">
                <span>Photo</span>
                <ImageDropzone
                  busy={busyId === "upload"}
                  onClear={clearEditImage}
                  onFile={(file) => void handleUpload(file, "product")}
                  url={editingProduct.imageUrl as string | null}
                />
              </div>
              <div className="admin-dialog-checks field-wide">
                <label className="muted" style={{ display: "flex", gap: 6, alignItems: "center" }}>
                  <input
                    checked={Boolean(editingProduct.isVeg)}
                    onChange={(e) =>
                      setEditingProduct({
                        ...editingProduct,
                        isVeg: e.target.checked,
                      })
                    }
                    type="checkbox"
                  />
                  Veg
                </label>
                <label className="muted" style={{ display: "flex", gap: 6, alignItems: "center" }}>
                  <input
                    checked={Boolean(editingProduct.isActive)}
                    onChange={(e) =>
                      setEditingProduct({
                        ...editingProduct,
                        isActive: e.target.checked,
                      })
                    }
                    type="checkbox"
                  />
                  Active
                </label>
              </div>
            </div>
          </AdminDialog>
        ) : null}

        {tab === "categories" &&
        !categorySlug &&
        !loading &&
        visibleCategories.length === 0 ? (
          <EmptyState />
        ) : null}
        {tab === "categories" &&
        categorySlug &&
        !loading &&
        products.length === 0 ? (
          <EmptyState label="No master products in this category." />
        ) : null}
        {tab === "master" && !loading && products.length === 0 ? (
          <EmptyState />
        ) : null}
        {tab === "listings" && !loading && listings.length === 0 ? (
          <EmptyState label="No custom listings waiting for review." />
        ) : null}

        {tab === "categories" &&
        !categorySlug &&
        !loading &&
        visibleCategories.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Photo</th>
                  <th>Name</th>
                  <th>Slug</th>
                  <th>Vendor kind</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {visibleCategories.map((category) => (
                  <tr key={category.id as string}>
                    <td>
                      <CatalogueThumb url={category.imageUrl as string | null} />
                    </td>
                    <td>
                      <button
                        className="link-button"
                        onClick={() => openCategory(category.slug as string)}
                        type="button"
                      >
                        {category.name as string}
                      </button>
                    </td>
                    <td>{category.slug as string}</td>
                    <td>{category.vendorKind as string}</td>
                    <td>
                      <StatusBadge
                        value={category.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                    <td className="actions-cell">
                      <button
                        className="secondary-button small"
                        onClick={() => openCategoryEditor(category)}
                        type="button"
                      >
                        Edit
                      </button>
                      <button
                        className="secondary-button small"
                        disabled={busyId === (category.id as string)}
                        onClick={() =>
                          void handleDeleteCategory(
                            category.id as string,
                            category.name as string,
                          )
                        }
                        type="button"
                      >
                        Delete
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "categories" &&
        categorySlug &&
        !loading &&
        products.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Photo</th>
                  <th>Name</th>
                  <th>Brand</th>
                  <th>Section</th>
                  <th>MRP</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {products.map((product) => {
                  return (
                  <tr key={product.id as string}>
                    <td>
                      <CatalogueThumb url={product.imageUrl as string | null} />
                    </td>
                    <td>{product.name as string}</td>
                    <td>{(product.brand as string) ?? "—"}</td>
                    <td>{(product.section as string) ?? "—"}</td>
                    <td>
                      {typeof product.suggestedMrpMinor === "number"
                        ? formatRupees(product.suggestedMrpMinor)
                        : "—"}
                    </td>
                    <td>
                      <StatusBadge
                        value={product.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                    <td className="actions-cell">
                      <button
                        className="secondary-button small"
                        onClick={() => openProductEditor(product)}
                        type="button"
                      >
                        Edit
                      </button>
                      <button
                        className="secondary-button small"
                        disabled={busyId === (product.id as string)}
                        onClick={() =>
                          void handleDeleteProduct(
                            product.id as string,
                            product.name as string,
                          )
                        }
                        type="button"
                      >
                        Delete
                      </button>
                    </td>
                  </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "master" && !loading && products.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Photo</th>
                  <th>Name</th>
                  <th>Brand</th>
                  <th>Category</th>
                  <th>MRP</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {products.map((product) => {
                  return (
                  <tr key={product.id as string}>
                    <td>
                      <CatalogueThumb url={product.imageUrl as string | null} />
                    </td>
                    <td>{product.name as string}</td>
                    <td>{(product.brand as string) ?? "—"}</td>
                    <td>{(product.categorySlug as string) ?? "—"}</td>
                    <td>
                      {typeof product.suggestedMrpMinor === "number"
                        ? formatRupees(product.suggestedMrpMinor)
                        : "—"}
                    </td>
                    <td>
                      <StatusBadge
                        value={product.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                    <td className="actions-cell">
                      <button
                        className="secondary-button small"
                        onClick={() => openProductEditor(product)}
                        type="button"
                      >
                        Edit
                      </button>
                      <button
                        className="secondary-button small"
                        disabled={busyId === (product.id as string)}
                        onClick={() =>
                          void handleDeleteProduct(
                            product.id as string,
                            product.name as string,
                          )
                        }
                        type="button"
                      >
                        Delete
                      </button>
                    </td>
                  </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "listings" && !loading && listings.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Photo</th>
                  <th>Item</th>
                  <th>Vendor</th>
                  <th>Price</th>
                  <th>Created</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {listings.map((listing) => {
                  const id = listing.id as string;
                  const priceMinor = Number(listing.priceMinor ?? listing.mrpMinor ?? 0);
                  return (
                    <tr key={id}>
                      <td>
                        <CatalogueThumb url={listing.imageUrl as string | null} />
                      </td>
                      <td>
                        <strong>{listing.name as string}</strong>
                      </td>
                      <td>{(listing.vendorName as string) ?? "—"}</td>
                      <td>{formatRupees(priceMinor)}</td>
                      <td>{formatDate(listing.createdAt as string)}</td>
                      <td className="actions-cell">
                        <button
                          className="secondary-button small"
                          disabled={busyId === id}
                          onClick={() => void handleReview(id, "clear")}
                          type="button"
                        >
                          Mark reviewed
                        </button>
                        <button
                          className="primary-button small"
                          disabled={busyId === id}
                          onClick={() => void handleReview(id, "add_to_master")}
                          type="button"
                        >
                          Add to master
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "master" ||
        tab === "listings" ||
        (tab === "categories" && categorySlug) ? (
          <Pagination
            limit={tab === "categories" ? CATEGORY_PRODUCT_LIMIT : LIMIT}
            offset={offset}
            total={total}
            onPageChange={setOffset}
          />
        ) : null}
      </Panel>
    </>
  );
}
