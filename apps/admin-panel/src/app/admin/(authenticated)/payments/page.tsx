"use client";

import { useEffect, useState } from "react";

import { fetchPayments, fetchRefunds } from "@/lib/admin-api";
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

export default function PaymentsPage() {
  const [tab, setTab] = useState<"payments" | "refunds">("payments");
  const [payments, setPayments] = useState<Array<Record<string, unknown>>>([]);
  const [refunds, setRefunds] = useState<Array<Record<string, unknown>>>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        if (tab === "payments") {
          const result = await fetchPayments({ limit: LIMIT, offset });
          if (!active) return;
          setPayments(result.data);
          setTotal(result.total);
        } else {
          const result = await fetchRefunds({ limit: LIMIT, offset });
          if (!active) return;
          setRefunds(result.data);
          setTotal(result.total);
        }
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
  }, [tab, offset]);

  return (
    <>
      <PageHeader
        description="Platform fees, payment status and refunds ledger."
        title="Payments & ledger"
      />

      <div className="tab-row">
        <button
          className={tab === "payments" ? "tab-button active" : "tab-button"}
          onClick={() => {
            setOffset(0);
            setTab("payments");
          }}
          type="button"
        >
          Payments
        </button>
        <button
          className={tab === "refunds" ? "tab-button active" : "tab-button"}
          onClick={() => {
            setOffset(0);
            setTab("refunds");
          }}
          type="button"
        >
          Refunds
        </button>
      </div>

      <Panel>
        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}

        {tab === "payments" && !loading && payments.length === 0 ? (
          <EmptyState />
        ) : null}
        {tab === "refunds" && !loading && refunds.length === 0 ? (
          <EmptyState />
        ) : null}

        {tab === "payments" && !loading && payments.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Provider</th>
                  <th>Mode</th>
                  <th>Amount</th>
                  <th>Status</th>
                  <th>Date</th>
                </tr>
              </thead>
              <tbody>
                {payments.map((payment) => (
                  <tr key={payment.id as string}>
                    <td>{payment.orderId as string}</td>
                    <td>{payment.provider as string}</td>
                    <td>{payment.paymentMode as string}</td>
                    <td>{formatCurrency(payment.amount as string)}</td>
                    <td><StatusBadge value={payment.status as string} /></td>
                    <td>{formatDate(payment.createdAt as string)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {tab === "refunds" && !loading && refunds.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Order</th>
                  <th>Provider</th>
                  <th>Amount</th>
                  <th>Status</th>
                  <th>Reason</th>
                  <th>Date</th>
                </tr>
              </thead>
              <tbody>
                {refunds.map((refund) => (
                  <tr key={refund.id as string}>
                    <td>{refund.orderId as string}</td>
                    <td>{refund.provider as string}</td>
                    <td>{formatCurrency(refund.amount as string)}</td>
                    <td><StatusBadge value={refund.status as string} /></td>
                    <td>{(refund.reason as string) ?? "—"}</td>
                    <td>{formatDate(refund.createdAt as string)}</td>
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

      <Panel title="Blocked capabilities">
        <p className="muted">
          Settlements, vendor wallet payouts and ledger batch operations are not
          implemented in the backend yet. This view shows payment and refund
          records only.
        </p>
      </Panel>
    </>
  );
}
