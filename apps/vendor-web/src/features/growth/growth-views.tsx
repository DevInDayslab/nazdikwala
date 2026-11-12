"use client";

import { FormEvent, useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { useParams, useRouter } from "next/navigation";

import {
  asArray,
  asNumber,
  asString,
  EmptyState,
  ErrorState,
  formatMinor,
  LoadingState,
  PageHeader,
  Panel,
  StatCard,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { paintThenSync } from "@/lib/optimistic";
import { uploadImageFile } from "@/lib/media";
import {
  createAdCampaign,
  createAdsWalletTopUp,
  getAdCampaign,
  getAdCampaignAnalytics,
  getAdsWallet,
  getAdsWalletTransactions,
  listAdCampaigns,
  listCategories,
  listJobs,
  listProducts,
  pauseAdCampaign,
  resumeAdCampaign,
  verifyAdsWalletTopUp,
} from "@/lib/vendor-api";

declare global {
  interface Window {
    Razorpay?: new (options: Record<string, unknown>) => { open: () => void };
  }
}

async function loadRazorpay() {
  if (window.Razorpay) return;
  await new Promise<void>((resolve, reject) => {
    const script = document.createElement("script");
    script.src = "https://checkout.razorpay.com/v1/checkout.js";
    script.onload = () => resolve();
    script.onerror = () => reject(new Error("Could not load Razorpay"));
    document.body.appendChild(script);
  });
}

export function GrowthView() {
  const { user } = useAuth();
  const [campaigns, setCampaigns] = useState<Array<Record<string, unknown>>>([]);
  const [wallet, setWallet] = useState<Record<string, unknown> | null>(null);
  const [transactions, setTransactions] = useState<Array<Record<string, unknown>>>([]);
  const [topUp, setTopUp] = useState("500");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    try {
      const [campaignResult, walletResult, txResult] = await Promise.all([
        listAdCampaigns(),
        getAdsWallet(),
        getAdsWalletTransactions(),
      ]);
      setCampaigns(campaignResult.data ?? []);
      setWallet(walletResult);
      setTransactions(txResult.data ?? asArray(walletResult.transactions));
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  async function topUpWallet() {
    const amountMinor = Math.round(Number(topUp) * 100);
    const session = await createAdsWalletTopUp(amountMinor);
    await loadRazorpay();
    const keyId = asString(session.keyId);
    const orderId = asString(session.razorpayOrderId);
    await new Promise<void>((resolve, reject) => {
      const Razorpay = window.Razorpay;
      if (!Razorpay) {
        reject(new Error("Razorpay unavailable"));
        return;
      }
      const checkout = new Razorpay({
        key: keyId,
        amount: amountMinor,
        currency: "INR",
        order_id: orderId,
        name: "Nazdikwala Ads",
        prefill: { contact: user?.phone },
        handler: async (response: {
          razorpay_order_id: string;
          razorpay_payment_id: string;
          razorpay_signature: string;
        }) => {
          try {
            await verifyAdsWalletTopUp({
              razorpayOrderId: response.razorpay_order_id,
              razorpayPaymentId: response.razorpay_payment_id,
              razorpaySignature: response.razorpay_signature,
            });
            await load();
            resolve();
          } catch (err) {
            reject(err);
          }
        },
      });
      checkout.open();
    });
  }

  if (loading) return <LoadingState />;

  return (
    <>
      <PageHeader
        title="Growth"
        description="Campaigns and ads wallet."
        action={
          <Link className="primary-button small" href="/growth/new">
            New campaign
          </Link>
        }
      />
      {error ? <ErrorState message={error} /> : null}
      <section className="stat-grid">
        <StatCard label="Wallet" value={formatMinor(asNumber(wallet?.balanceMinor))} />
        <StatCard label="Campaigns" value={campaigns.length} />
      </section>
      <Panel title="Top up wallet">
        <div className="filters-row">
          <input onChange={(event) => setTopUp(event.target.value)} value={topUp} />
          <button className="primary-button small" onClick={() => void topUpWallet()} type="button">
            Pay with Razorpay
          </button>
        </div>
      </Panel>
      <Panel title="Campaigns">
        {campaigns.length === 0 ? (
          <EmptyState label="No campaigns yet." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Status</th>
                  <th>Budget</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {campaigns.map((campaign) => (
                  <tr key={asString(campaign.id)}>
                    <td>{asString(campaign.name, "Campaign")}</td>
                    <td>
                      <StatusBadge value={asString(campaign.status, "DRAFT")} />
                    </td>
                    <td>{formatMinor(asNumber(campaign.budgetMinor))}</td>
                    <td>
                      <Link className="detail-link" href={`/growth/${asString(campaign.id)}`}>
                        Open
                      </Link>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
      <Panel title="Wallet transactions">
        {transactions.length === 0 ? (
          <EmptyState label="No transactions." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Type</th>
                  <th>Amount</th>
                  <th>When</th>
                </tr>
              </thead>
              <tbody>
                {transactions.map((row) => (
                  <tr key={asString(row.id)}>
                    <td>{asString(row.type)}</td>
                    <td>{formatMinor(asNumber(row.amountMinor))}</td>
                    <td>{asString(row.createdAt)}</td>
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

export function GrowthCreateView() {
  const router = useRouter();
  const [name, setName] = useState("");
  const [adType, setAdType] = useState("SPONSORED_VENDOR");
  const [budget, setBudget] = useState("500");
  const [bid, setBid] = useState("5");
  const [productId, setProductId] = useState("");
  const [categoryId, setCategoryId] = useState("");
  const [jobId, setJobId] = useState("");
  const [products, setProducts] = useState<Array<Record<string, unknown>>>([]);
  const [categories, setCategories] = useState<Array<Record<string, unknown>>>([]);
  const [jobs, setJobs] = useState<Array<Record<string, unknown>>>([]);
  const [image, setImage] = useState<File | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    void (async () => {
      const [productResult, categoryResult, jobResult] = await Promise.all([
        listProducts(),
        listCategories(),
        listJobs(),
      ]);
      setProducts(productResult.data ?? []);
      const categoryData = Array.isArray(categoryResult)
        ? categoryResult
        : categoryResult.data ?? [];
      setCategories(categoryData);
      setJobs(jobResult.data ?? []);
    })();
  }, []);

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      let imageUrl: string | undefined;
      if (image) {
        imageUrl = (await uploadImageFile(image, "ad_creative")).url;
      }
      const startsAt = new Date().toISOString();
      await createAdCampaign({
        name,
        adType,
        productId: adType === "SPONSORED_PRODUCT" ? productId || undefined : undefined,
        categoryId: adType === "CATEGORY_BOOST" ? categoryId || undefined : undefined,
        jobId: adType === "JOB_BOOST" ? jobId || undefined : undefined,
        imageUrl,
        budgetMinor: Math.round(Number(budget) * 100),
        bidAmountMinor: Math.round(Number(bid) * 100),
        startsAt,
        submit: true,
      });
      router.replace("/growth");
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <PageHeader title="Create campaign" />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        <form className="login-form" onSubmit={onSubmit}>
          <label className="field">
            <span>Name</span>
            <input onChange={(event) => setName(event.target.value)} required value={name} />
          </label>
          <label className="field">
            <span>Type</span>
            <select onChange={(event) => setAdType(event.target.value)} value={adType}>
              <option value="SPONSORED_VENDOR">Promote shop</option>
              <option value="SPONSORED_PRODUCT">Promote product</option>
              <option value="CATEGORY_BOOST">Category boost</option>
              <option value="JOB_BOOST">Job boost</option>
            </select>
          </label>
          {adType === "SPONSORED_PRODUCT" ? (
            <label className="field">
              <span>Product</span>
              <select onChange={(event) => setProductId(event.target.value)} value={productId}>
                <option value="">Select</option>
                {products.map((product) => (
                  <option key={asString(product.id)} value={asString(product.id)}>
                    {asString(product.name)}
                  </option>
                ))}
              </select>
            </label>
          ) : null}
          {adType === "CATEGORY_BOOST" ? (
            <label className="field">
              <span>Category</span>
              <select onChange={(event) => setCategoryId(event.target.value)} value={categoryId}>
                <option value="">Select</option>
                {categories.map((category) => (
                  <option
                    key={asString(category.id || category.slug)}
                    value={asString(category.id || category.slug)}
                  >
                    {asString(category.name || category.label || category.slug)}
                  </option>
                ))}
              </select>
            </label>
          ) : null}
          {adType === "JOB_BOOST" ? (
            <label className="field">
              <span>Job</span>
              <select onChange={(event) => setJobId(event.target.value)} value={jobId}>
                <option value="">Select</option>
                {jobs.map((job) => (
                  <option key={asString(job.id)} value={asString(job.id)}>
                    {asString(job.title)}
                  </option>
                ))}
              </select>
            </label>
          ) : null}
          <label className="field">
            <span>Budget (₹)</span>
            <input onChange={(event) => setBudget(event.target.value)} value={budget} />
          </label>
          <label className="field">
            <span>Bid (₹)</span>
            <input onChange={(event) => setBid(event.target.value)} value={bid} />
          </label>
          <label className="field">
            <span>Creative</span>
            <input accept="image/*" onChange={(event) => setImage(event.target.files?.[0] ?? null)} type="file" />
          </label>
          <button className="primary-button" disabled={busy} type="submit">
            {busy ? "Creating…" : "Create"}
          </button>
        </form>
      </Panel>
    </>
  );
}

export function GrowthDetailView() {
  const params = useParams<{ id: string }>();
  const [campaign, setCampaign] = useState<Record<string, unknown> | null>(null);
  const [analytics, setAnalytics] = useState<Record<string, unknown> | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      const [nextCampaign, nextAnalytics] = await Promise.all([
        getAdCampaign(params.id),
        getAdCampaignAnalytics(params.id).catch(() => null),
      ]);
      setCampaign(nextCampaign);
      setAnalytics(nextAnalytics);
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }, [params.id]);

  useEffect(() => {
    void load();
  }, [load]);

  function setCampaignStatus(status: string, request: () => Promise<unknown>) {
    if (!campaign) return;
    const previous = campaign;
    setError(null);
    paintThenSync(
      () => setCampaign({ ...previous, status }),
      request,
      () => setCampaign(previous),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  if (!campaign) return error ? <ErrorState message={error} /> : <LoadingState />;

  return (
    <>
      <PageHeader
        title={asString(campaign.name, "Campaign")}
        action={<StatusBadge value={asString(campaign.status, "DRAFT")} />}
      />
      <section className="stat-grid">
        <StatCard label="Impressions" value={asNumber(analytics?.impressions)} />
        <StatCard label="Clicks" value={asNumber(analytics?.clicks)} />
        <StatCard label="Spent" value={formatMinor(asNumber(analytics?.spentMinor ?? campaign.spentMinor))} />
      </section>
      <Panel title="Controls">
        <div className="actions-row">
          <button
            className="secondary-button"
            onClick={() => setCampaignStatus("PAUSED", () => pauseAdCampaign(params.id))}
            type="button"
          >
            Pause
          </button>
          <button
            className="primary-button"
            onClick={() => setCampaignStatus("ACTIVE", () => resumeAdCampaign(params.id))}
            type="button"
          >
            Resume
          </button>
        </div>
      </Panel>
    </>
  );
}
