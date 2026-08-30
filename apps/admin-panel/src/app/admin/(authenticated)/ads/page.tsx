"use client";

import { useEffect, useState } from "react";

import { fetchAdCampaigns } from "@/lib/admin-api";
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
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchAdCampaigns({ limit: LIMIT, offset });
        if (!active) return;
        setCampaigns(result.data);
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
  }, [offset]);

  return (
    <>
      <PageHeader
        description="Sponsored listings, boosts and campaign spend."
        title="Advertising"
      />
      <Panel>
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
