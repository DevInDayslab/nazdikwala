"use client";

import { useEffect, useState } from "react";

import { ImageDropzone } from "@/components/admin/image-dropzone";
import {
  EmptyState,
  ErrorState,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  createHomeBanner,
  deleteHomeBanner,
  fetchHomeBanners,
  type HomeBanner,
  updateHomeBanner,
  uploadCatalogueImage,
} from "@/lib/admin-api";
import { resolveMediaUrl } from "@/lib/api-client";

// Screens of the customer app a banner can open.
const LINKS = [
  { value: "", label: "Nothing (picture only)" },
  { value: "/home/shops", label: "Shops near you" },
  { value: "/home/shops?lateNight=true", label: "Late night shops" },
  { value: "/home/services", label: "Services" },
  { value: "/home/jobs", label: "Jobs" },
  { value: "/home/events", label: "Events" },
];

const BLANK = {
  title: "",
  imageUrl: "",
  backgroundColor: "#C2410C",
  link: "/home/shops",
  sortOrder: "0",
};

export default function HomeBannersPage() {
  const [banners, setBanners] = useState<HomeBanner[]>([]);
  const [form, setForm] = useState(BLANK);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    try {
      setBanners((await fetchHomeBanners()).data);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, []);

  async function run(action: () => Promise<unknown>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  function reset() {
    setForm(BLANK);
    setEditingId(null);
  }

  function edit(banner: HomeBanner) {
    setEditingId(banner.id);
    setForm({
      title: banner.title,
      imageUrl: banner.imageUrl,
      backgroundColor: banner.backgroundColor,
      link: banner.link ?? "",
      sortOrder: String(banner.sortOrder),
    });
  }

  function save() {
    const body = {
      title: form.title.trim(),
      imageUrl: form.imageUrl,
      backgroundColor: form.backgroundColor,
      link: form.link || null,
      sortOrder: Number(form.sortOrder) || 0,
    };
    void run(async () => {
      if (editingId) {
        await updateHomeBanner(editingId, body);
      } else {
        await createHomeBanner({ ...body, isActive: true });
      }
      reset();
    });
  }

  return (
    <>
      <PageHeader
        title="Home banners"
        description="Promos at the top of the customer app. Paid vendor ads take their place where they are running; with no banners here, the app shows its built-in ones."
      />

      {error ? <ErrorState message={error} /> : null}

      <Panel title={editingId ? "Edit banner" : "Add banner"}>
        <ImageDropzone
          url={form.imageUrl}
          busy={busy}
          onFile={(file) =>
            void run(async () => {
              const imageUrl = await uploadCatalogueImage(file);
              setForm((current) => ({ ...current, imageUrl }));
            })
          }
        />
        <p className="muted small">
          1170 × 480 px, with the text drawn into the picture. The colour below
          fills the space around it, so match the picture&apos;s background.
        </p>
        <div className="filters-row">
          <input
            placeholder="Title (read aloud to screen readers)"
            maxLength={120}
            value={form.title}
            onChange={(e) => setForm({ ...form, title: e.target.value })}
          />
          <input
            aria-label="Background colour"
            type="color"
            value={form.backgroundColor}
            onChange={(e) =>
              setForm({ ...form, backgroundColor: e.target.value })
            }
          />
          <select
            aria-label="Opens"
            value={form.link}
            onChange={(e) => setForm({ ...form, link: e.target.value })}
          >
            {LINKS.map((link) => (
              <option key={link.value} value={link.value}>
                {link.label}
              </option>
            ))}
          </select>
          <input
            aria-label="Order"
            type="number"
            min={0}
            max={999}
            value={form.sortOrder}
            onChange={(e) => setForm({ ...form, sortOrder: e.target.value })}
          />
          <button
            className="primary-button"
            disabled={busy || !form.title.trim() || !form.imageUrl}
            onClick={save}
            type="button"
          >
            {editingId ? "Save" : "Add"}
          </button>
          {editingId ? (
            <button className="secondary-button" onClick={reset} type="button">
              Cancel
            </button>
          ) : null}
        </div>
      </Panel>

      <Panel>
        {loading ? <LoadingState /> : null}
        {!loading && banners.length === 0 ? <EmptyState /> : null}
        {banners.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Banner</th>
                  <th>Title</th>
                  <th>Opens</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {banners.map((banner) => (
                  <tr key={banner.id}>
                    <td>{banner.sortOrder}</td>
                    <td>
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img
                        alt=""
                        src={resolveMediaUrl(banner.imageUrl) ?? ""}
                        width={156}
                        height={64}
                        style={{
                          objectFit: "contain",
                          background: banner.backgroundColor,
                          borderRadius: 6,
                        }}
                      />
                    </td>
                    <td>{banner.title}</td>
                    <td>
                      {LINKS.find((l) => l.value === (banner.link ?? ""))
                        ?.label ?? banner.link}
                    </td>
                    <td>
                      <StatusBadge
                        value={banner.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                    <td>
                      <button
                        className="secondary-button small"
                        disabled={busy}
                        onClick={() => edit(banner)}
                        type="button"
                      >
                        Edit
                      </button>{" "}
                      <button
                        className="secondary-button small"
                        disabled={busy}
                        onClick={() =>
                          void run(() =>
                            updateHomeBanner(banner.id, {
                              isActive: !banner.isActive,
                            }),
                          )
                        }
                        type="button"
                      >
                        {banner.isActive ? "Hide" : "Show"}
                      </button>{" "}
                      <button
                        className="secondary-button small"
                        disabled={busy}
                        onClick={() => {
                          if (!window.confirm(`Delete "${banner.title}"?`)) {
                            return;
                          }
                          if (editingId === banner.id) reset();
                          void run(() => deleteHomeBanner(banner.id));
                        }}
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
      </Panel>
    </>
  );
}
