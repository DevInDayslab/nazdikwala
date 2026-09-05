"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import {
  fetchDeliveryPartners,
  verifyDeliveryPartner,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  EmptyState,
  ErrorState,
  formatCurrency,
  formatDate,
  LoadingState,
  PageHeader,
  Pagination,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

const LIMIT = 25;

export default function DeliveryPage() {
  const [partners, setPartners] = useState<Array<Record<string, unknown>>>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchDeliveryPartners({ limit: LIMIT, offset });
      setPartners(result.data);
      setTotal(result.total);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, [offset]);

  async function handleVerify(
    partnerId: string,
    status: "VERIFIED" | "REJECTED" | "SUSPENDED",
  ) {
    try {
      await verifyDeliveryPartner(partnerId, status);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  return (
    <>
      <PageHeader
        description="Partner status, assignments and COD cash-in-hand."
        title="Delivery partners"
      />
      <Panel>
        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && partners.length === 0 ? <EmptyState /> : null}

        {!loading && partners.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Phone</th>
                  <th>Verification</th>
                  <th>Availability</th>
                  <th>Cash in hand</th>
                  <th>Cash limit</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {partners.map((partner) => (
                  <tr key={partner.id as string}>
                    <td>
                      <Link
                        className="detail-link"
                        href={`/admin/delivery/${partner.id as string}`}
                      >
                        {(partner.name as string) ?? "—"}
                      </Link>
                    </td>
                    <td>{partner.phone as string}</td>
                    <td>
                      <StatusBadge value={partner.verificationStatus as string} />
                    </td>
                    <td>
                      <StatusBadge value={partner.availabilityStatus as string} />
                    </td>
                    <td>{formatCurrency(partner.cashInHand as string)}</td>
                    <td>{formatCurrency(partner.cashLimit as string)}</td>
                    <td className="actions-cell">
                      <button
                        className="primary-button small"
                        onClick={() =>
                          void handleVerify(partner.id as string, "VERIFIED")
                        }
                        type="button"
                      >
                        Verify
                      </button>
                      <button
                        className="secondary-button small"
                        onClick={() =>
                          void handleVerify(partner.id as string, "SUSPENDED")
                        }
                        type="button"
                      >
                        Suspend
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
