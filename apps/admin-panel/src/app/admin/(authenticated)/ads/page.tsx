"use client";

import { useEffect, useState } from "react";

import { fetchAdCampaigns, reviewAdCampaign } from "@/lib/admin-api";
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

export default function AdsPage() {
  const [campaigns, setCampaigns] = useState<Array<Record<string, unknown>>>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [status, setStatus] = useState("PENDING");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);

  async function load() {
    setLoading(true);
    setError(null);
    try {
      const result = await fetchAdCampaigns({
        limit: LIMIT,
        offset,
        status: status || undefined,
      });
      setCampaigns(result.data);
      setTotal(result.total);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load();
  }, [offset, status]);

  async function handleReview(id: string, action: "APPROVE" | "REJECT") {
    setBusyId(id);
    setError(null);
    try {
      await reviewAdCampaign(id, action);
      await load();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusyId(null);
    }
  }

  return (
    <>
      <PageHeader
        description="Review pending campaigns, then track spend on live boosts."
        title="Advertising"
      />
      <Panel>
        <div className="filters-row">
          <select
            value={status}
            onChange={(e) => {
              setOffset(0);
              setStatus(e.target.value);
            }}
          >
            <option value="PENDING">Pending</option>
            <option value="ACTIVE">Active</option>
            <option value="PAUSED">Paused</option>
            <option value="REJECTED">Rejected</option>
            <option value="COMPLETED">Completed</option>
            <option value="DRAFT">Draft</option>
            <option value="">All</option>
          </select>
        </div>
        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && campaigns.length === 0 ? <EmptyState /> : null}

        {!loading && campaigns.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Campaign</th>
                  <th>Vendor</th>
                  <th>Status</th>
                  <th>Budget (₹)</th>
                  <th>Spent (₹)</th>
                  <th>Starts</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {campaigns.map((campaign) => (
                  <tr key={campaign.id as string}>
                    <td>{campaign.name as string}</td>
                    <td>{campaign.vendorId as string}</td>
                    <td><StatusBadge value={campaign.status as string} /></td>
                    <td>
                      {((campaign.budgetMinor as number) / 100).toFixed(2)}
                    </td>
                    <td>
                      {((campaign.spentMinor as number) / 100).toFixed(2)}
                    </td>
                    <td>{formatDate(campaign.startsAt as string)}</td>
                    <td>
                      {campaign.status === "PENDING" ? (
                        <div className="actions-row">
                          <button
                            className="primary-button small"
                            disabled={busyId === campaign.id}
                            onClick={() =>
                              void handleReview(campaign.id as string, "APPROVE")
                            }
                            type="button"
                          >
                            Approve
                          </button>
                          <button
                            className="secondary-button small"
                            disabled={busyId === campaign.id}
                            onClick={() =>
                              void handleReview(campaign.id as string, "REJECT")
                            }
                            type="button"
                          >
                            Reject
                          </button>
                        </div>
                      ) : null}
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
