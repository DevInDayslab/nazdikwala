"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import { fetchVendors } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import type { VendorSummary } from "@/lib/types";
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

export default function VendorsPage() {
  const [vendors, setVendors] = useState<VendorSummary[]>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [search, setSearch] = useState("");
  const [verificationStatus, setVerificationStatus] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchVendors({
          limit: LIMIT,
          offset,
          search: search || undefined,
          verificationStatus: verificationStatus || undefined,
        });
        if (!active) return;
        setVendors(result.data);
        setTotal(result.total);
      } catch (err) {
        if (!active) return;
        setError(getApiErrorMessage(err));
      } finally {
        if (active) setLoading(false);
      }
    })();
    return () => {
      active = false;
    };
  }, [offset, search, verificationStatus]);

  return (
    <>
      <PageHeader
        description="Verification, status and storefront oversight."
        title="Vendors"
      />
      <Panel>
        <div className="filters-row">
          <input
            placeholder="Search shop, phone, ID"
            value={search}
            onChange={(e) => {
              setOffset(0);
              setSearch(e.target.value);
            }}
          />
          <select
            value={verificationStatus}
            onChange={(e) => {
              setOffset(0);
              setVerificationStatus(e.target.value);
            }}
          >
            <option value="">All verification</option>
            <option value="PENDING">Pending</option>
            <option value="VERIFIED">Verified</option>
            <option value="REJECTED">Rejected</option>
            <option value="SUSPENDED">Suspended</option>
          </select>
        </div>

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && vendors.length === 0 ? <EmptyState /> : null}

        {!loading && vendors.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Shop</th>
                  <th>Phone</th>
                  <th>Locality</th>
                  <th>Verification</th>
                  <th>Operational</th>
                  <th>Joined</th>
                </tr>
              </thead>
              <tbody>
                {vendors.map((vendor) => (
                  <tr key={vendor.id}>
                    <td>
                      <Link className="detail-link" href={`/admin/vendors/${vendor.id}`}>
                        {vendor.name}
                      </Link>
                    </td>
                    <td>{vendor.phone ?? "—"}</td>
                    <td>{vendor.locality ?? "—"}</td>
                    <td><StatusBadge value={vendor.verificationStatus} /></td>
                    <td>
                      <StatusBadge value={vendor.operationalStatus ?? "—"} />
                    </td>
                    <td>{formatDate(vendor.createdAt)}</td>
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
