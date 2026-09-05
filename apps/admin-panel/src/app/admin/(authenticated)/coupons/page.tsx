"use client";

import { useEffect, useState } from "react";

import {
  createPlatformCoupon,
  fetchCoupons,
  updateCouponStatus,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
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

export default function CouponsPage() {
  const [coupons, setCoupons] = useState<Array<Record<string, unknown>>>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [fundingSource, setFundingSource] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [form, setForm] = useState({
    code: "",
    discountType: "PERCENTAGE",
    discountValue: "10",
    label: "",
  });

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchCoupons({
        limit: LIMIT,
        offset,
        fundingSource: fundingSource || undefined,
      });
      setCoupons(result.data);
      setTotal(result.total);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, [offset, fundingSource]);

  async function handleCreate() {
    try {
      await createPlatformCoupon({
        code: form.code,
        discountType: form.discountType,
        discountValue: form.discountValue,
        label: form.label || undefined,
      });
      setForm({ code: "", discountType: "PERCENTAGE", discountValue: "10", label: "" });
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  async function toggleCoupon(couponId: string, isActive: boolean) {
    try {
      await updateCouponStatus(couponId, isActive);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        description="Platform-funded coupons apply only on Razorpay orders."
        title="Coupons"
      />

      <Panel title="Create platform coupon">
        <div className="filters-row">
          <input
            placeholder="Code"
            value={form.code}
            onChange={(e) => setForm({ ...form, code: e.target.value })}
          />
          <select
            value={form.discountType}
            onChange={(e) => setForm({ ...form, discountType: e.target.value })}
          >
            <option value="PERCENTAGE">Percentage</option>
            <option value="FIXED_AMOUNT">Fixed amount</option>
            <option value="FREE_DELIVERY">Free delivery</option>
          </select>
          <input
            placeholder="Discount value"
            value={form.discountValue}
            onChange={(e) => setForm({ ...form, discountValue: e.target.value })}
          />
          <input
            placeholder="Label"
            value={form.label}
            onChange={(e) => setForm({ ...form, label: e.target.value })}
          />
          <button
            className="primary-button"
            disabled={!form.code.trim()}
            onClick={() => void handleCreate()}
            type="button"
          >
            Create
          </button>
        </div>
        <p className="muted small">
          Platform coupons are enforced at checkout for Razorpay only. Direct UPI
          orders cannot use platform-funded discounts per PRD.
        </p>
      </Panel>

      <Panel>
        <div className="filters-row">
          <select
            value={fundingSource}
            onChange={(e) => {
              setOffset(0);
              setFundingSource(e.target.value);
            }}
          >
            <option value="">All funding</option>
            <option value="PLATFORM">Platform</option>
            <option value="VENDOR">Vendor</option>
          </select>
        </div>

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && coupons.length === 0 ? <EmptyState /> : null}

        {!loading && coupons.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Code</th>
                  <th>Funding</th>
                  <th>Type</th>
                  <th>Value</th>
                  <th>Redemptions</th>
                  <th>Status</th>
                  <th>Expires</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {coupons.map((coupon) => (
                  <tr key={coupon.id as string}>
                    <td>{coupon.code as string}</td>
                    <td>{coupon.fundingSource as string}</td>
                    <td>{coupon.discountType as string}</td>
                    <td>{coupon.discountValue as string}</td>
                    <td>{coupon.redemptionCount as number}</td>
                    <td>
                      <StatusBadge
                        value={coupon.isActive ? "ACTIVE" : "SUSPENDED"}
                      />
                    </td>
                    <td>{formatDate(coupon.expiresAt as string)}</td>
                    <td>
                      <button
                        className="secondary-button small"
                        onClick={() =>
                          void toggleCoupon(
                            coupon.id as string,
                            !coupon.isActive,
                          )
                        }
                        type="button"
                      >
                        {coupon.isActive ? "Deactivate" : "Activate"}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        <Pagination
          limit={LIMIT}
          offset={offset}
          total={total}
          onPageChange={setOffset}
        />
      </Panel>
    </>
  );
}
