"use client";

import { useEffect, useState } from "react";
import { useParams } from "next/navigation";

import { fetchDeliveryPartner } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  ErrorState,
  formatCurrency,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

export default function DeliveryPartnerDetailPage() {
  const params = useParams<{ partnerId: string }>();
  const partnerId = params.partnerId;
  const [data, setData] = useState<Record<string, unknown> | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchDeliveryPartner(partnerId);
        if (!active) return;
        setData(result as Record<string, unknown>);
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
  }, [partnerId]);

  const partner = data?.partner as Record<string, unknown> | undefined;
  const assignments =
    (data?.assignments as Array<Record<string, unknown>>) ?? [];

  return (
    <>
      <PageHeader
        title={(partner?.name as string) ?? "Delivery partner"}
        description="Assignments and COD float monitoring."
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="detail" /> : null}

      {!loading && partner ? (
        <Panel title="Profile">
          <dl className="detail-grid">
            <div className="detail-row">
              <dt>Phone</dt>
              <dd>{partner.phone as string}</dd>
            </div>
            <div className="detail-row">
              <dt>Vehicle</dt>
              <dd>{(partner.vehicleType as string) ?? "—"}</dd>
            </div>
            <div className="detail-row">
              <dt>Verification</dt>
              <dd>
                <StatusBadge value={partner.verificationStatus as string} />
              </dd>
            </div>
            <div className="detail-row">
              <dt>Availability</dt>
              <dd>
                <StatusBadge value={partner.availabilityStatus as string} />
              </dd>
            </div>
            <div className="detail-row">
              <dt>Cash in hand</dt>
              <dd>{formatCurrency(partner.cashInHand as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Cash limit</dt>
              <dd>{formatCurrency(partner.cashLimit as string)}</dd>
            </div>
            <div className="detail-row">
              <dt>Joined</dt>
              <dd>{formatDate(partner.createdAt as string)}</dd>
            </div>
          </dl>
        </Panel>
      ) : null}

      {!loading ? (
        <Panel title="Assignments">
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Order</th>
                <th>Status</th>
                <th>Type</th>
                <th>Assigned</th>
                <th>Delivered</th>
              </tr>
            </thead>
            <tbody>
              {assignments.map((delivery) => (
                <tr key={delivery.id as string}>
                  <td>{delivery.orderId as string}</td>
                  <td><StatusBadge value={delivery.status as string} /></td>
                  <td>{delivery.deliveryType as string}</td>
                  <td>{formatDate(delivery.assignedAt as string)}</td>
                  <td>{formatDate(delivery.deliveredAt as string)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>
      ) : null}
    </>
  );
}
