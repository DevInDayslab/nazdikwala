"use client";

import { useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";

import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { ErrorState, PageHeader, Panel } from "@/components/vendor/ui";
import { uploadImageFile } from "@/lib/media";
import {
  connectBillingBaba,
  createVendor,
  listCategories,
  listMasterProducts,
  searchMasterProducts,
} from "@/lib/vendor-api";
import {
  OTHER_BUSINESS_CATEGORY,
  vendorHomeDestination,
} from "@/lib/vendor-home";
import type { VendorOperatingHour } from "@/lib/types";

const STEPS = [
  "Shop",
  "Photos",
  "Category",
  "Catalog",
  "Fulfillment",
  "Hours",
];

const DEFAULT_HOURS: VendorOperatingHour[] = Array.from({ length: 7 }, (_, dayOfWeek) => ({
  dayOfWeek,
  opensAt: "09:00",
  closesAt: "22:30",
  isClosed: false,
}));

const DAY_LABELS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

const OTHER_CATEGORY = OTHER_BUSINESS_CATEGORY;

type CategoryOption = {
  id: string;
  label: string;
  vendorKind: "SHOP" | "SERVICE_PROVIDER";
};

function categoriesFromApi(
  result:
    | { data?: Array<Record<string, unknown>> }
    | Array<Record<string, unknown>>,
): CategoryOption[] {
  const rows = Array.isArray(result) ? result : result.data ?? [];
  const mapped = rows
    .map((row) => {
      const id = String(row.slug ?? row.id ?? "");
      if (!id) return null;
      return {
        id,
        label: String(row.name ?? id),
        vendorKind:
          row.vendorKind === "SERVICE_PROVIDER"
            ? ("SERVICE_PROVIDER" as const)
            : ("SHOP" as const),
      };
    })
    .filter((row): row is CategoryOption => row !== null);
  return [...mapped, OTHER_CATEGORY];
}

type Draft = {
  shopName: string;
  latitude: string;
  longitude: string;
  locality: string;
  categoryId: string;
  customCategoryLabel: string;
  fssaiLicense: string;
  supportsDelivery: boolean;
  deliveryFee: string;
  supportsBooking: boolean;
  upiId: string;
  hours: VendorOperatingHour[];
};

export function OnboardingWizard() {
  const router = useRouter();
  const { isAuthenticated, isLoading, vendor, refreshVendor } = useAuth();
  const [step, setStep] = useState(0);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [coverFile, setCoverFile] = useState<File | null>(null);
  const [profileFile, setProfileFile] = useState<File | null>(null);
  const [upiQrFile, setUpiQrFile] = useState<File | null>(null);
  const [masterQuery, setMasterQuery] = useState("");
  const [masterHits, setMasterHits] = useState<Array<Record<string, unknown>>>([]);
  const [billingStoreId, setBillingStoreId] = useState("");
  const [categories, setCategories] = useState<CategoryOption[]>([OTHER_CATEGORY]);
  const [draft, setDraft] = useState<Draft>({
    shopName: "",
    latitude: "28.61",
    longitude: "77.21",
    locality: "",
    categoryId: "grocery-kirana",
    customCategoryLabel: "",
    fssaiLicense: "",
    supportsDelivery: true,
    deliveryFee: "20",
    supportsBooking: false,
    upiId: "",
    hours: DEFAULT_HOURS,
  });

  useEffect(() => {
    if (isLoading) return;
    if (!isAuthenticated) {
      router.replace("/login");
      return;
    }
    const dest = vendorHomeDestination(vendor);
    if (dest !== "/onboarding") router.replace(dest);
  }, [isAuthenticated, isLoading, router, vendor]);

  useEffect(() => {
    void (async () => {
      try {
        const result = await listCategories();
        const next = categoriesFromApi(result);
        setCategories(next);
        setDraft((current) => ({
          ...current,
          categoryId: next.some((item) => item.id === current.categoryId)
            ? current.categoryId
            : (next[0]?.id ?? OTHER_CATEGORY.id),
        }));
      } catch (err) {
        setError(getApiErrorMessage(err));
      }
    })();
  }, []);

  const selectedCategory = useMemo(
    () => categories.find((item) => item.id === draft.categoryId),
    [categories, draft.categoryId],
  );

  async function searchCatalog() {
    setError(null);
    try {
      if (masterQuery.trim()) {
        const result = await searchMasterProducts(masterQuery.trim());
        setMasterHits(result.data ?? []);
        return;
      }
      const result = await listMasterProducts(draft.categoryId);
      setMasterHits(result.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  async function submit() {
    if (draft.shopName.trim().length < 2) {
      setError("Enter a shop name.");
      setStep(0);
      return;
    }
    setBusy(true);
    setError(null);
    try {
      const cover = coverFile
        ? await uploadImageFile(coverFile, "vendor_banner")
        : null;
      const profile = profileFile
        ? await uploadImageFile(profileFile, "profile_image")
        : null;
      const upiQr = upiQrFile
        ? await uploadImageFile(upiQrFile, "upi_qr")
        : null;
      const lat = Number(draft.latitude);
      const lng = Number(draft.longitude);
      await createVendor({
        name: draft.shopName.trim(),
        latitude: Number.isFinite(lat) ? lat : undefined,
        longitude: Number.isFinite(lng) ? lng : undefined,
        locality: draft.locality.trim() || undefined,
        address: draft.locality.trim() || undefined,
        categorySlug: draft.categoryId === "other" ? undefined : draft.categoryId,
        customCategoryLabel:
          draft.categoryId === "other"
            ? draft.customCategoryLabel.trim()
            : undefined,
        vendorKind: selectedCategory?.vendorKind ?? "SHOP",
        supportsDelivery: draft.supportsDelivery,
        deliveryFee: Number(draft.deliveryFee) || 0,
        supportsBooking: draft.supportsBooking,
        upiId: draft.upiId.trim() || undefined,
        upiQrUrl: upiQr?.url,
        fssaiLicense: draft.fssaiLicense.trim() || undefined,
        coverImageUrl: cover?.url,
        imageUrl: profile?.url,
        openTime: draft.hours.find((day) => !day.isClosed)?.opensAt,
        closeTime: draft.hours.find((day) => !day.isClosed)?.closesAt,
        operatingHours: draft.hours,
      });
      if (billingStoreId.trim()) {
        try {
          await connectBillingBaba(billingStoreId.trim());
        } catch {
          // Shop is created even if Billing Baba connect fails.
        }
      }
      await refreshVendor();
      router.replace("/pending");
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  if (isLoading || !isAuthenticated || vendorHomeDestination(vendor) !== "/onboarding") {
    return (
      <main className="login-page">
        <p className="muted">Loading…</p>
      </main>
    );
  }

  return (
    <main className="login-page" style={{ alignItems: "start", paddingTop: 48 }}>
      <div style={{ width: "min(720px, 100%)" }}>
        <PageHeader
          title="Set up your shop"
          description="Same onboarding as the vendor app, on desktop."
        />
        <div className="wizard-steps">
          {STEPS.map((label, index) => (
            <span className={index === step ? "active" : ""} key={label}>
              {index + 1}. {label}
            </span>
          ))}
        </div>
        {error ? <ErrorState message={error} /> : null}
        <Panel>
          {step === 0 ? (
            <div className="login-form">
              <label className="field">
                <span>Shop name</span>
                <input
                  onChange={(event) =>
                    setDraft((current) => ({ ...current, shopName: event.target.value }))
                  }
                  value={draft.shopName}
                />
              </label>
              <label className="field">
                <span>Locality / address</span>
                <input
                  onChange={(event) =>
                    setDraft((current) => ({ ...current, locality: event.target.value }))
                  }
                  value={draft.locality}
                />
              </label>
              <label className="field">
                <span>Latitude</span>
                <input
                  onChange={(event) =>
                    setDraft((current) => ({ ...current, latitude: event.target.value }))
                  }
                  value={draft.latitude}
                />
              </label>
              <label className="field">
                <span>Longitude</span>
                <input
                  onChange={(event) =>
                    setDraft((current) => ({ ...current, longitude: event.target.value }))
                  }
                  value={draft.longitude}
                />
              </label>
            </div>
          ) : null}
          {step === 1 ? (
            <div className="login-form">
              <label className="field">
                <span>Banner photo</span>
                <input
                  accept="image/*"
                  onChange={(event) => setCoverFile(event.target.files?.[0] ?? null)}
                  type="file"
                />
              </label>
              <label className="field">
                <span>Owner / shop photo</span>
                <input
                  accept="image/*"
                  onChange={(event) => setProfileFile(event.target.files?.[0] ?? null)}
                  type="file"
                />
              </label>
            </div>
          ) : null}
          {step === 2 ? (
            <div className="login-form">
              <label className="field">
                <span>Business category</span>
                <select
                  onChange={(event) =>
                    setDraft((current) => ({ ...current, categoryId: event.target.value }))
                  }
                  value={draft.categoryId}
                >
                  {categories.map((category) => (
                    <option key={category.id} value={category.id}>
                      {category.label}
                    </option>
                  ))}
                </select>
              </label>
              {draft.categoryId === "other" ? (
                <label className="field">
                  <span>Custom category</span>
                  <input
                    onChange={(event) =>
                      setDraft((current) => ({
                        ...current,
                        customCategoryLabel: event.target.value,
                      }))
                    }
                    value={draft.customCategoryLabel}
                  />
                </label>
              ) : null}
              <label className="field">
                <span>FSSAI license (food shops)</span>
                <input
                  maxLength={14}
                  onChange={(event) =>
                    setDraft((current) => ({
                      ...current,
                      fssaiLicense: event.target.value,
                    }))
                  }
                  value={draft.fssaiLicense}
                />
              </label>
            </div>
          ) : null}
          {step === 3 ? (
            <div className="login-form">
              <label className="field">
                <span>Search master catalog</span>
                <input
                  onChange={(event) => setMasterQuery(event.target.value)}
                  value={masterQuery}
                />
              </label>
              <button className="secondary-button" onClick={() => void searchCatalog()} type="button">
                Search
              </button>
              <p className="muted small">
                {masterHits.length} results. You can add products after launch from Catalog.
              </p>
              <label className="field">
                <span>Billing Baba store ID (optional)</span>
                <input
                  onChange={(event) => setBillingStoreId(event.target.value)}
                  value={billingStoreId}
                />
              </label>
            </div>
          ) : null}
          {step === 4 ? (
            <div className="login-form">
              <label className="field">
                <span>UPI ID</span>
                <input
                  onChange={(event) =>
                    setDraft((current) => ({ ...current, upiId: event.target.value }))
                  }
                  placeholder="shop@upi"
                  value={draft.upiId}
                />
              </label>
              <label className="field">
                <span>UPI QR image</span>
                <input
                  accept="image/*"
                  onChange={(event) => setUpiQrFile(event.target.files?.[0] ?? null)}
                  type="file"
                />
              </label>
              <label className="field">
                <span>Delivery fee (₹)</span>
                <input
                  onChange={(event) =>
                    setDraft((current) => ({
                      ...current,
                      deliveryFee: event.target.value,
                    }))
                  }
                  value={draft.deliveryFee}
                />
              </label>
              <label className="field">
                <span>
                  <input
                    checked={draft.supportsDelivery}
                    onChange={(event) =>
                      setDraft((current) => ({
                        ...current,
                        supportsDelivery: event.target.checked,
                      }))
                    }
                    type="checkbox"
                  />{" "}
                  Offers delivery
                </span>
              </label>
              <label className="field">
                <span>
                  <input
                    checked={draft.supportsBooking}
                    onChange={(event) =>
                      setDraft((current) => ({
                        ...current,
                        supportsBooking: event.target.checked,
                      }))
                    }
                    type="checkbox"
                  />{" "}
                  Takes bookings
                </span>
              </label>
            </div>
          ) : null}
          {step === 5 ? (
            <div className="login-form">
              {draft.hours.map((day, index) => (
                <div className="filters-row" key={day.dayOfWeek}>
                  <strong style={{ minWidth: 48 }}>{DAY_LABELS[day.dayOfWeek]}</strong>
                  <input
                    onChange={(event) =>
                      setDraft((current) => {
                        const hours = current.hours.slice();
                        hours[index] = { ...hours[index], opensAt: event.target.value };
                        return { ...current, hours };
                      })
                    }
                    type="time"
                    value={day.opensAt}
                  />
                  <input
                    onChange={(event) =>
                      setDraft((current) => {
                        const hours = current.hours.slice();
                        hours[index] = { ...hours[index], closesAt: event.target.value };
                        return { ...current, hours };
                      })
                    }
                    type="time"
                    value={day.closesAt}
                  />
                  <label>
                    <input
                      checked={day.isClosed}
                      onChange={(event) =>
                        setDraft((current) => {
                          const hours = current.hours.slice();
                          hours[index] = { ...hours[index], isClosed: event.target.checked };
                          return { ...current, hours };
                        })
                      }
                      type="checkbox"
                    />{" "}
                    Closed
                  </label>
                </div>
              ))}
            </div>
          ) : null}
          <div className="actions-row" style={{ marginTop: 24 }}>
            <button
              className="secondary-button"
              disabled={step === 0 || busy}
              onClick={() => setStep((value) => Math.max(0, value - 1))}
              type="button"
            >
              Back
            </button>
            {step < STEPS.length - 1 ? (
              <button
                className="primary-button"
                onClick={() => setStep((value) => value + 1)}
                type="button"
              >
                Continue
              </button>
            ) : (
              <button
                className="primary-button"
                disabled={busy}
                onClick={() => void submit()}
                type="button"
              >
                {busy ? "Submitting…" : "Submit for verification"}
              </button>
            )}
          </div>
        </Panel>
      </div>
    </main>
  );
}
