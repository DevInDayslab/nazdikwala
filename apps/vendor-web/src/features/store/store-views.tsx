"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import Link from "next/link";

import {
  asNumber,
  asString,
  EmptyState,
  ErrorState,
  formatMinor,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { resolveMediaUrl } from "@/lib/api-client";
import { uploadImageFile } from "@/lib/media";
import { qrSvg } from "@/lib/qr";
import { shopQrPayload } from "@/lib/vendor-home";
import {
  createCoupon,
  deleteCoupon,
  listCoupons,
  updateCouponActive,
  updateOperatingHours,
  updatePaymentProfile,
  updateVendorProfile,
} from "@/lib/vendor-api";
import type { VendorOperatingHour } from "@/lib/types";

const DAY_LABELS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

export function StoreHubView() {
  const { vendor, refreshVendor } = useAuth();
  const [name, setName] = useState(vendor?.name ?? "");
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    setName(vendor?.name ?? "");
  }, [vendor]);

  async function saveName() {
    try {
      await updateVendorProfile({ name });
      await refreshVendor();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader title="Store" description="Hours, payments, QR, and offers." />
      {error ? <ErrorState message={error} /> : null}
      <Panel title="Shop profile">
        <label className="field">
          <span>Shop name</span>
          <input onChange={(event) => setName(event.target.value)} value={name} />
        </label>
        <div className="actions-row" style={{ marginTop: 16 }}>
          <button className="primary-button small" onClick={() => void saveName()} type="button">
            Save
          </button>
        </div>
      </Panel>
      <Panel title="Settings">
        <div className="actions-row">
          <Link className="detail-link" href="/store/hours">Operating hours</Link>
          <Link className="detail-link" href="/store/payment">Payment & fulfillment</Link>
          <Link className="detail-link" href="/store/qr">Shop QR</Link>
          <Link className="detail-link" href="/store/offers">Offers</Link>
        </div>
      </Panel>
    </>
  );
}

export function StoreHoursView() {
  const { vendor, refreshVendor } = useAuth();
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

  async function save() {
    try {
      await updateOperatingHours(hours);
      await refreshVendor();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader title="Operating hours" />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {hours.map((day, index) => (
          <div className="filters-row" key={day.dayOfWeek}>
            <strong style={{ minWidth: 48 }}>{DAY_LABELS[day.dayOfWeek] ?? day.dayOfWeek}</strong>
            <input
              onChange={(event) => {
                const next = hours.slice();
                next[index] = { ...next[index], opensAt: event.target.value };
                setHours(next);
              }}
              type="time"
              value={day.opensAt}
            />
            <input
              onChange={(event) => {
                const next = hours.slice();
                next[index] = { ...next[index], closesAt: event.target.value };
                setHours(next);
              }}
              type="time"
              value={day.closesAt}
            />
            <label>
              <input
                checked={day.isClosed}
                onChange={(event) => {
                  const next = hours.slice();
                  next[index] = { ...next[index], isClosed: event.target.checked };
                  setHours(next);
                }}
                type="checkbox"
              />{" "}
              Closed
            </label>
          </div>
        ))}
        <button className="primary-button" onClick={() => void save()} type="button">
          Save hours
        </button>
      </Panel>
    </>
  );
}

export function StorePaymentView() {
  const { vendor, refreshVendor } = useAuth();
  const [upiId, setUpiId] = useState(vendor?.paymentProfile?.upiId ?? "");
  const [error, setError] = useState<string | null>(null);

  async function save(event: FormEvent) {
    event.preventDefault();
    try {
      await updatePaymentProfile({ upiId });
      await refreshVendor();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  async function uploadQr(file: File) {
    try {
      const uploaded = await uploadImageFile(file, "upi_qr");
      await updatePaymentProfile({ upiId, upiQrUrl: uploaded.url });
      await refreshVendor();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  const qrUrl = resolveMediaUrl(vendor?.paymentProfile?.upiQrUrl);

  return (
    <>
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
              if (file) void uploadQr(file);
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

export function StoreOffersView() {
  const [coupons, setCoupons] = useState<Array<Record<string, unknown>>>([]);
  const [percent, setPercent] = useState("10");
  const [minOrder, setMinOrder] = useState("100");
  const [error, setError] = useState<string | null>(null);
  const { vendor, refreshVendor } = useAuth();

  async function load() {
    const result = await listCoupons();
    setCoupons(result.data ?? []);
  }

  useEffect(() => {
    void load().catch((err) => setError(getApiErrorMessage(err)));
  }, []);

  return (
    <>
      <PageHeader title="Offers" description="Percentage coupons, same as the vendor app." />
      {error ? <ErrorState message={error} /> : null}
      <Panel title="Create coupon">
        <div className="filters-row">
          <input onChange={(event) => setPercent(event.target.value)} placeholder="% off" value={percent} />
          <input onChange={(event) => setMinOrder(event.target.value)} placeholder="Min order ₹" value={minOrder} />
          <button
            className="primary-button small"
            onClick={() =>
              void (async () => {
                await createCoupon({
                  code: `SAVE${percent}${Date.now() % 100000}`,
                  discountType: "PERCENTAGE",
                  discountValue: Number(percent) || 10,
                  minimumOrderValue: Number(minOrder) || 0,
                });
                await load();
              })()
            }
            type="button"
          >
            Create
          </button>
        </div>
      </Panel>
      <Panel title="Late night">
        <p className="muted small">Current flag: {vendor?.isLateNight ? "on" : "off"}</p>
        <button
          className="secondary-button small"
          onClick={() =>
            void (async () => {
              await updateVendorProfile({ isLateNight: !vendor?.isLateNight });
              await refreshVendor();
            })()
          }
          type="button"
        >
          Toggle late-night clearance
        </button>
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
                    <td className="actions-cell">
                      <button
                        className="link-button"
                        onClick={() =>
                          void (async () => {
                            await updateCouponActive(asString(coupon.id), coupon.isActive === false);
                            await load();
                          })()
                        }
                        type="button"
                      >
                        Toggle
                      </button>
                      <button
                        className="link-button"
                        onClick={() =>
                          void (async () => {
                            await deleteCoupon(asString(coupon.id));
                            await load();
                          })()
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
        )}
      </Panel>
    </>
  );
}
