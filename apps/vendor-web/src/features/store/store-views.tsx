"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import { Bell, Bike, Clock, CreditCard, QrCode, Tag } from "lucide-react";
import Link from "next/link";

import {
  asNumber,
  asString,
  EmptyState,
  ErrorState,
  formatMinor,
  PageBackNav,
  PageHeader,
  Panel,
  StatusBadge,
  ToggleSwitch,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { paintThenSync } from "@/lib/optimistic";
import { resolveMediaUrl } from "@/lib/api-client";
import { uploadImageFile } from "@/lib/media";
import { qrSvg } from "@/lib/qr";
import { shopQrPayload, tenDigitPhone } from "@/lib/vendor-home";
import { displayBusinessName } from "@/lib/billing-baba-integration-types";
import {
  createCoupon,
  createDeliveryContact,
  deleteCoupon,
  deleteDeliveryContact,
  getBillingBabaIntegrationStatus,
  listCoupons,
  listDeliveryContacts,
  updateCouponActive,
  updateDeliveryContact,
  updateOperatingHours,
  updatePaymentProfile,
  updateVendorProfile,
} from "@/lib/vendor-api";
import type { VendorOperatingHour } from "@/lib/types";

const DAY_LABELS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

export function StoreHubView() {
  const { vendor, setVendorProfile } = useAuth();
  const [name, setName] = useState(vendor?.name ?? "");
  const [error, setError] = useState<string | null>(null);
  const [billingBabaSubtitle, setBillingBabaSubtitle] =
    useState("Billing Baba POS");

  useEffect(() => {
    setName(vendor?.name ?? "");
  }, [vendor]);

  useEffect(() => {
    let cancelled = false;
    void getBillingBabaIntegrationStatus()
      .then((status) => {
        if (cancelled) return;
        if (status.connected) {
          const business = displayBusinessName(status);
          setBillingBabaSubtitle(
            business ? `Billing Baba · ${business}` : "Billing Baba · Linked",
          );
          return;
        }
        setBillingBabaSubtitle("Billing Baba POS");
      })
      .catch(() => {
        if (!cancelled) setBillingBabaSubtitle("Billing Baba POS");
      });
    return () => {
      cancelled = true;
    };
  }, []);

  function saveName() {
    if (!vendor) return;
    const previous = vendor;
    const nextName = name.trim();
    setError(null);
    paintThenSync(
      () => setVendorProfile({ ...vendor, name: nextName }),
      () => updateVendorProfile({ name: nextName }),
      () => {
        setVendorProfile(previous);
        setName(previous.name);
      },
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  return (
    <>
      <PageHeader title="Store" description="Hours, payments, riders, QR, and offers." />
      {error ? <ErrorState message={error} /> : null}
      <Panel title="Shop profile">
        <label className="field">
          <span>Shop name</span>
          <input onChange={(event) => setName(event.target.value)} value={name} />
        </label>
        <div className="actions-row" style={{ marginTop: 16 }}>
          <button className="primary-button small" onClick={saveName} type="button">
            Save
          </button>
        </div>
      </Panel>
      <Panel title="Settings">
        <div className="store-settings-grid">
          <Link className="store-settings-tile" href="/store/hours">
            <span className="store-settings-tile-icon" aria-hidden>
              <Clock size={22} strokeWidth={1.75} />
            </span>
            <span className="store-settings-tile-label">Operating hours</span>
          </Link>
          <Link className="store-settings-tile" href="/store/payment">
            <span className="store-settings-tile-icon" aria-hidden>
              <CreditCard size={22} strokeWidth={1.75} />
            </span>
            <span className="store-settings-tile-label">Payment &amp; fulfillment</span>
          </Link>
          <Link className="store-settings-tile" href="/store/riders">
            <span className="store-settings-tile-icon" aria-hidden>
              <Bike size={22} strokeWidth={1.75} />
            </span>
            <span className="store-settings-tile-label">Riders</span>
          </Link>
          <Link className="store-settings-tile" href="/store/qr">
            <span className="store-settings-tile-icon" aria-hidden>
              <QrCode size={22} strokeWidth={1.75} />
            </span>
            <span className="store-settings-tile-label">Shop QR</span>
          </Link>
          <Link className="store-settings-tile" href="/store/offers">
            <span className="store-settings-tile-icon" aria-hidden>
              <Tag size={22} strokeWidth={1.75} />
            </span>
            <span className="store-settings-tile-label">Offers</span>
          </Link>
          <Link className="store-settings-tile" href="/store/notifications">
            <span className="store-settings-tile-icon" aria-hidden>
              <Bell size={22} strokeWidth={1.75} />
            </span>
            <span className="store-settings-tile-label">Notifications</span>
          </Link>
        </div>
        <Link className="integration-store-link" href="/integrations">
          <span>
            <strong>Billing Baba POS</strong>
            <p className="muted small" style={{ margin: "4px 0 0" }}>
              {billingBabaSubtitle}
            </p>
          </span>
          <span aria-hidden className="muted">
            →
          </span>
        </Link>
      </Panel>
    </>
  );
}

export function StoreHoursView() {
  const { vendor, setVendorProfile } = useAuth();
  const [hours, setHours] = useState<VendorOperatingHour[]>(
    vendor?.operatingHours?.length
      ? vendor.operatingHours
      : Array.from({ length: 7 }, (_, dayOfWeek) => ({
          dayOfWeek,
          opensAt: "09:00",
          closesAt: "22:30",
          isClosed: false,
        })),
  );
  const [error, setError] = useState<string | null>(null);

  function save() {
    if (!vendor) return;
    const previous = vendor;
    setError(null);
    paintThenSync(
      () => setVendorProfile({ ...vendor, operatingHours: hours }),
      () => updateOperatingHours(hours),
      () => setVendorProfile(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  return (
    <>
      <PageBackNav href="/store" label="Back to store" />
      <PageHeader title="Operating hours" />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {hours.map((day, index) => (
          <div className="filters-row store-hours-row" key={day.dayOfWeek}>
            <span className="store-hours-day">{DAY_LABELS[day.dayOfWeek] ?? day.dayOfWeek}</span>
            <input
              disabled={day.isClosed}
              onChange={(event) => {
                const next = hours.slice();
                next[index] = { ...next[index], opensAt: event.target.value };
                setHours(next);
              }}
              type="time"
              value={day.opensAt}
            />
            <input
              disabled={day.isClosed}
              onChange={(event) => {
                const next = hours.slice();
                next[index] = { ...next[index], closesAt: event.target.value };
                setHours(next);
              }}
              type="time"
              value={day.closesAt}
            />
            <span className="store-hours-closed">
              <span className="muted small">Closed</span>
              <ToggleSwitch
                checked={day.isClosed}
                label={`${DAY_LABELS[day.dayOfWeek] ?? day.dayOfWeek} closed`}
                onChange={(next) => {
                  const updated = hours.slice();
                  updated[index] = { ...updated[index], isClosed: next };
                  setHours(updated);
                }}
              />
            </span>
          </div>
        ))}
        <button className="primary-button" onClick={save} type="button">
          Save hours
        </button>
      </Panel>
    </>
  );
}

export function StorePaymentView() {
  const { vendor, setVendorProfile } = useAuth();
  const [upiId, setUpiId] = useState(vendor?.paymentProfile?.upiId ?? "");
  const [qrPreview, setQrPreview] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  function save(event: FormEvent) {
    event.preventDefault();
    if (!vendor) return;
    const previous = vendor;
    setError(null);
    paintThenSync(
      () =>
        setVendorProfile({
          ...vendor,
          paymentProfile: { ...vendor.paymentProfile, upiId },
        }),
      () => updatePaymentProfile({ upiId }),
      () => setVendorProfile(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  function uploadQr(file: File) {
    if (!vendor) return;
    const previous = vendor;
    const preview = URL.createObjectURL(file);
    setQrPreview(preview);
    setError(null);
    void uploadImageFile(file, "upi_qr")
      .then((uploaded) => updatePaymentProfile({ upiId, upiQrUrl: uploaded.url }))
      .then((updated) => {
        setVendorProfile(updated);
        setQrPreview(null);
        URL.revokeObjectURL(preview);
      })
      .catch((err: unknown) => {
        setVendorProfile(previous);
        setQrPreview(null);
        URL.revokeObjectURL(preview);
        setError(getApiErrorMessage(err));
      });
  }

  const qrUrl = qrPreview ?? resolveMediaUrl(vendor?.paymentProfile?.upiQrUrl);

  return (
    <>
      <PageBackNav href="/store" label="Back to store" />
      <PageHeader title="Payment & fulfillment" />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        <form className="login-form" onSubmit={save}>
          <label className="field">
            <span>UPI ID</span>
            <input onChange={(event) => setUpiId(event.target.value)} value={upiId} />
          </label>
          <label className="field">
            <span>UPI QR</span>
            <input accept="image/*" onChange={(event) => {
              const file = event.target.files?.[0];
              if (file) uploadQr(file);
            }} type="file" />
          </label>
          {qrUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img alt="UPI QR" className="preview-thumb" src={qrUrl} style={{ width: 160, height: 160 }} />
          ) : null}
          <button className="primary-button" type="submit">Save</button>
        </form>
      </Panel>
    </>
  );
}

export function StoreQrView() {
  const { vendor } = useAuth();
  const shopId = vendor?.nazdikwalaId || vendor?.id || "";
  const payload = shopQrPayload(shopId);
  const svg = useMemo(() => qrSvg(payload), [payload]);

  return (
    <>
      <PageBackNav href="/store" label="Back to store" />
      <PageHeader title="Shop QR" description="Customers scan this to open your shop." />
      <Panel>
        <div className="qr-box" dangerouslySetInnerHTML={{ __html: svg }} />
        <p className="muted small" style={{ marginTop: 16 }}>{payload}</p>
        <button
          className="secondary-button"
          onClick={() => void navigator.clipboard.writeText(payload)}
          type="button"
        >
          Copy shop link
        </button>
        <p className="muted small" style={{ marginTop: 12 }}>
          PDF download coming soon.
        </p>
      </Panel>
    </>
  );
}

export function StoreRidersView() {
  const [riders, setRiders] = useState<Array<{ id: string; name: string; phone: string }>>([]);
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [editingId, setEditingId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    const result = await listDeliveryContacts();
    setRiders(result.data ?? []);
  }

  useEffect(() => {
    void load().catch((err) => setError(getApiErrorMessage(err)));
  }, []);

  function resetForm() {
    setName("");
    setPhone("");
    setEditingId(null);
  }

  function save() {
    const riderPhone = tenDigitPhone(phone);
    const riderName = name.trim();
    if (!riderName || riderPhone.length !== 10) return;
    const previous = riders;
    const tempId = editingId ?? `local-${Date.now().toString(36)}`;
    const draft = { id: tempId, name: riderName, phone: riderPhone };
    setError(null);
    resetForm();
    setRiders((rows) =>
      editingId
        ? rows.map((row) => (row.id === editingId ? draft : row))
        : [...rows, draft],
    );
    const request = editingId
      ? updateDeliveryContact(editingId, riderName, riderPhone)
      : createDeliveryContact(riderName, riderPhone);
    void request
      .then((saved) => {
        if (!saved?.id) return;
        setRiders((rows) => rows.map((row) => (row.id === tempId ? saved : row)));
      })
      .catch((err: unknown) => {
        setRiders(previous);
        setEditingId(editingId);
        setName(riderName);
        setPhone(riderPhone);
        setError(getApiErrorMessage(err));
      });
  }

  function startEdit(rider: { id: string; name: string; phone: string }) {
    setEditingId(rider.id);
    setName(rider.name);
    setPhone(rider.phone);
  }

  return (
    <>
      <PageBackNav href="/store" label="Back to store" />
      <PageHeader
        title="Riders"
        description="Saved delivery partners for self-delivery. Assign them from the vendor app when marking an order out for delivery."
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel title={editingId ? "Edit rider" : "Add rider"}>
        <div className="filters-row">
          <input
            onChange={(event) => setName(event.target.value)}
            placeholder="Rider name"
            value={name}
          />
          <input
            inputMode="numeric"
            maxLength={10}
            onChange={(event) =>
              setPhone(event.target.value.replace(/\D/g, "").slice(0, 10))
            }
            placeholder="10-digit mobile"
            value={phone}
          />
          <button
            className="primary-button small"
            disabled={!name.trim() || phone.length !== 10}
            onClick={save}
            type="button"
          >
            {editingId ? "Save changes" : "Add rider"}
          </button>
          {editingId ? (
            <button className="secondary-button small" onClick={resetForm} type="button">
              Cancel
            </button>
          ) : null}
        </div>
      </Panel>
      <Panel title="Saved riders">
        {riders.length === 0 ? (
          <EmptyState label="No riders saved yet." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Phone</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {riders.map((rider) => (
                  <tr key={rider.id}>
                    <td>{rider.name}</td>
                    <td>{rider.phone}</td>
                    <td className="coupon-actions-cell">
                      <div className="coupon-row-actions">
                        <button
                          className="secondary-button small"
                          onClick={() => startEdit(rider)}
                          type="button"
                        >
                          Edit
                        </button>
                        <button
                          className="coupon-delete-button"
                          onClick={() => {
                            const previous = riders;
                            if (editingId === rider.id) resetForm();
                            paintThenSync(
                              () => setRiders((rows) => rows.filter((row) => row.id !== rider.id)),
                              () =>
                                rider.id.startsWith("local-")
                                  ? Promise.resolve()
                                  : deleteDeliveryContact(rider.id),
                              () => setRiders(previous),
                              (err) => setError(getApiErrorMessage(err)),
                            );
                          }}
                          type="button"
                        >
                          Delete
                        </button>
                      </div>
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

export function StoreOffersView() {
  const [coupons, setCoupons] = useState<Array<Record<string, unknown>>>([]);
  const [percent, setPercent] = useState("10");
  const [minOrder, setMinOrder] = useState("100");
  const [error, setError] = useState<string | null>(null);
  const { vendor, setVendorProfile } = useAuth();

  async function load() {
    const result = await listCoupons();
    setCoupons(result.data ?? []);
  }

  function setCouponActiveOptimistic(couponId: string, next: boolean) {
    const previous = coupons.find((row) => asString(row.id) === couponId)?.isActive;
    setCoupons((rows) =>
      rows.map((row) => (asString(row.id) === couponId ? { ...row, isActive: next } : row)),
    );
    void updateCouponActive(couponId, next).catch((err) => {
      setCoupons((rows) =>
        rows.map((row) =>
          asString(row.id) === couponId ? { ...row, isActive: previous } : row,
        ),
      );
      setError(getApiErrorMessage(err));
    });
  }

  useEffect(() => {
    void load().catch((err) => setError(getApiErrorMessage(err)));
  }, []);

  return (
    <>
      <PageBackNav href="/store" label="Back to store" />
      <PageHeader title="Offers" description="Percentage coupons, same as the vendor app." />
      {error ? <ErrorState message={error} /> : null}
      <Panel title="Create coupon">
        <div className="filters-row">
          <input onChange={(event) => setPercent(event.target.value)} placeholder="% off" value={percent} />
          <input onChange={(event) => setMinOrder(event.target.value)} placeholder="Min order ₹" value={minOrder} />
          <button
            className="primary-button small"
            onClick={() => {
              const discountValue = Number(percent) || 10;
              const minimumOrderValue = Number(minOrder) || 0;
              const code = `SAVE${percent}${Date.now() % 100000}`;
              const tempId = `local-${Date.now().toString(36)}`;
              setError(null);
              setCoupons((rows) => [
                { id: tempId, code, discountValue, minimumOrderValue, isActive: true },
                ...rows,
              ]);
              void createCoupon({
                code,
                discountType: "PERCENTAGE",
                discountValue,
                minimumOrderValue,
              })
                .then((created) => {
                  const id =
                    created && typeof created === "object" && "id" in created
                      ? String(created.id)
                      : "";
                  if (!id) {
                    void load();
                    return;
                  }
                  setCoupons((rows) =>
                    rows.map((row) =>
                      asString(row.id) === tempId ? { ...row, ...created, id } : row,
                    ),
                  );
                })
                .catch((err: unknown) => {
                  setCoupons((rows) => rows.filter((row) => asString(row.id) !== tempId));
                  setError(getApiErrorMessage(err));
                });
            }}
            type="button"
          >
            Create
          </button>
        </div>
      </Panel>
      <Panel title="Late night">
        <div className="pref-row">
          <div className="pref-row-copy">
            <p className="pref-row-label">Late-night clearance</p>
            <p className="muted small">
              {vendor?.isLateNight ? "On" : "Off"}
            </p>
          </div>
          <ToggleSwitch
            checked={Boolean(vendor?.isLateNight)}
            label="Late-night clearance"
            onChange={(next) => {
              if (!vendor) return;
              const previous = vendor;
              setError(null);
              paintThenSync(
                () => setVendorProfile({ ...vendor, isLateNight: next }),
                () => updateVendorProfile({ isLateNight: next }),
                () => setVendorProfile(previous),
                (err) => setError(getApiErrorMessage(err)),
              );
            }}
          />
        </div>
      </Panel>
      <Panel title="Coupons">
        {coupons.length === 0 ? (
          <EmptyState label="No coupons yet." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Code</th>
                  <th>Discount</th>
                  <th>Min</th>
                  <th>Status</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {coupons.map((coupon) => (
                  <tr key={asString(coupon.id)}>
                    <td>{asString(coupon.code)}</td>
                    <td>{asNumber(coupon.discountValue ?? coupon.discountPercent)}%</td>
                    <td>
                      {formatMinor(
                        asNumber(coupon.minOrderMinor, asNumber(coupon.minimumOrderValue) * 100),
                      )}
                    </td>
                    <td>
                      <StatusBadge value={coupon.isActive === false ? "INACTIVE" : "ACTIVE"} />
                    </td>
                    <td className="coupon-actions-cell">
                      <div className="coupon-row-actions">
                        <ToggleSwitch
                          checked={coupon.isActive !== false}
                          label={`Coupon ${asString(coupon.code)} active`}
                          onChange={(next) =>
                            setCouponActiveOptimistic(asString(coupon.id), next)
                          }
                        />
                        <button
                          className="coupon-delete-button"
                          onClick={() => {
                            const couponId = asString(coupon.id);
                            const previous = coupons;
                            setError(null);
                            paintThenSync(
                              () =>
                                setCoupons((rows) =>
                                  rows.filter((row) => asString(row.id) !== couponId),
                                ),
                              () =>
                                couponId.startsWith("local-")
                                  ? Promise.resolve()
                                  : deleteCoupon(couponId),
                              () => setCoupons(previous),
                              (err) => setError(getApiErrorMessage(err)),
                            );
                          }}
                          type="button"
                        >
                          Delete
                        </button>
                      </div>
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
