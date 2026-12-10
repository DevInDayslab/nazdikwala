"use client";

import { useCallback, useEffect, useState } from "react";

import { BusyButtonLabel, ErrorState, LoadingState, Panel } from "@/components/vendor/ui";
import {
  getBillingBabaIntegrationStatus,
  getBillingBabaReconciliation,
  listBillingBabaEntityMappings,
  patchBillingBabaEntityMapping,
  patchBillingBabaIntegrationSettings,
  runBillingBabaCatalogReconcile,
  type BillingBabaEntityMapping,
  type BillingBabaReconciliationStatus,
} from "@/lib/vendor-api";

type BillingBabaCatalogPanelProps = {
  onReconcileStarted?: () => void;
};

export function BillingBabaCatalogPanel({
  onReconcileStarted,
}: BillingBabaCatalogPanelProps) {
  const [mappings, setMappings] = useState<BillingBabaEntityMapping[]>([]);
  const [reconciliation, setReconciliation] =
    useState<BillingBabaReconciliationStatus | null>(null);
  const [pricingSource, setPricingSource] = useState<"BILLING_BABA" | "NAZDIKWALA">(
    "BILLING_BABA",
  );
  const [autoMarkOutOfStock, setAutoMarkOutOfStock] = useState(false);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState<
    "idle" | "reconcile" | "pricing" | "mapping" | "stock"
  >("idle");
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [page, integration] = await Promise.all([
        listBillingBabaEntityMappings({
          entity_type: "PRODUCT_ITEM",
          limit: 50,
        }),
        getBillingBabaIntegrationStatus(),
      ]);
      setMappings(page.data);
      const settings = integration.settings;
      const rawPricing = settings?.default_marketplace_pricing_source;
      if (rawPricing === "NAZDIKWALA" || rawPricing === "BILLING_BABA") {
        setPricingSource(rawPricing);
      }
      setAutoMarkOutOfStock(settings?.auto_mark_out_of_stock_when_zero === true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to load mappings");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  async function handleReconcile() {
    setBusy("reconcile");
    setError(null);
    try {
      const status = await runBillingBabaCatalogReconcile();
      setReconciliation(status);
      onReconcileStarted?.();
      const poll = window.setInterval(async () => {
        try {
          const next = await getBillingBabaReconciliation();
          setReconciliation(next);
          if (next.reconciliation_status !== "IN_PROGRESS") {
            window.clearInterval(poll);
            setBusy("idle");
            await load();
          }
        } catch {
          window.clearInterval(poll);
          setBusy("idle");
        }
      }, 2500);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Reconcile failed");
      setBusy("idle");
    }
  }

  async function handleAutoStockToggle(next: boolean) {
    setBusy("stock");
    setError(null);
    try {
      await patchBillingBabaIntegrationSettings({
        autoMarkOutOfStockWhenZero: next,
      });
      setAutoMarkOutOfStock(next);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Settings update failed");
    } finally {
      setBusy("idle");
    }
  }

  async function handlePricingSave() {
    setBusy("pricing");
    setError(null);
    try {
      await patchBillingBabaIntegrationSettings({
        defaultMarketplacePricingSource: pricingSource,
      });
    } catch (e) {
      setError(e instanceof Error ? e.message : "Settings update failed");
    } finally {
      setBusy("idle");
    }
  }

  async function handleOverride(
    mapping: BillingBabaEntityMapping,
    override: "BILLING_BABA" | "NAZDIKWALA" | null,
  ) {
    setBusy("mapping");
    setError(null);
    try {
      await patchBillingBabaEntityMapping(mapping.entity_mapping_id, {
        pricing: { marketplace_pricing_source_override: override },
      });
      await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Mapping update failed");
    } finally {
      setBusy("idle");
    }
  }

  if (loading) {
    return <LoadingState embedded />;
  }

  return (
    <Panel title="Catalog links & pricing" className="mt-6">
      {error ? <ErrorState message={error} /> : null}

      <label className="mb-4 flex cursor-pointer items-start justify-between gap-4 rounded border border-border bg-muted/30 p-3 text-sm">
        <span>
          <span className="font-medium">Mark out of stock at zero</span>
          <span className="mt-1 block text-muted-foreground">
            When enabled, synced Billing Baba items are marked out of stock on
            Gloxal when available quantity reaches zero, and marked in stock
            again when quantity is restored.
          </span>
        </span>
        <input
          type="checkbox"
          className="mt-1 h-4 w-4 shrink-0"
          checked={autoMarkOutOfStock}
          disabled={busy !== "idle"}
          onChange={(e) => void handleAutoStockToggle(e.target.checked)}
        />
      </label>

      <div className="mb-4 flex flex-wrap items-end gap-3">
        <label className="flex flex-col gap-1 text-sm">
          Default listing price source
          <select
            className="rounded border border-border bg-background px-2 py-1"
            value={pricingSource}
            onChange={(e) =>
              setPricingSource(e.target.value as "BILLING_BABA" | "NAZDIKWALA")
            }
            disabled={busy !== "idle"}
          >
            <option value="BILLING_BABA">Billing Baba sale price</option>
            <option value="NAZDIKWALA">Gloxal only</option>
          </select>
        </label>
        <button
          type="button"
          className="rounded bg-primary px-3 py-1.5 text-sm text-primary-foreground disabled:opacity-50"
          disabled={busy !== "idle"}
          onClick={() => void handlePricingSave()}
        >
          <BusyButtonLabel
            busy={busy === "pricing"}
            busyLabel="Saving…"
            label="Save pricing policy"
          />
        </button>
        <button
          type="button"
          className="rounded border border-border px-3 py-1.5 text-sm disabled:opacity-50"
          disabled={busy === "reconcile"}
          onClick={() => void handleReconcile()}
        >
          <BusyButtonLabel
            busy={busy === "reconcile"}
            busyLabel="Matching…"
            label="Run catalog match"
          />
        </button>
      </div>

      {reconciliation ? (
        <p className="mb-3 text-sm text-muted-foreground">
          Reconcile: {reconciliation.reconciliation_status}
          {reconciliation.percent_complete != null
            ? ` · ${reconciliation.percent_complete}%`
            : null}
        </p>
      ) : null}

      {mappings.length === 0 ? (
        <p className="text-sm text-muted-foreground">
          No product links yet. Add matching barcode/SKU on both sides, then run catalog match.
        </p>
      ) : (
        <div className="overflow-x-auto">
          <table className="w-full text-left text-sm">
            <thead>
              <tr className="border-b border-border text-muted-foreground">
                <th className="py-2 pr-2">Status</th>
                <th className="py-2 pr-2">NW product</th>
                <th className="py-2 pr-2">BB item</th>
                <th className="py-2">Price override</th>
              </tr>
            </thead>
            <tbody>
              {mappings.map((row) => (
                <tr key={row.entity_mapping_id} className="border-b border-border/60">
                  <td className="py-2 pr-2">{row.mapping_status}</td>
                  <td className="py-2 pr-2 font-mono text-xs">
                    {row.nazdikwala_product_id?.slice(0, 8) ?? "—"}…
                  </td>
                  <td className="py-2 pr-2 font-mono text-xs">
                    {row.billing_baba_item_id?.slice(0, 8) ?? "—"}…
                  </td>
                  <td className="py-2">
                    <select
                      className="rounded border border-border bg-background px-1 py-0.5 text-xs"
                      disabled={busy !== "idle"}
                      value={
                        row.pricing?.marketplace_pricing_source_override ?? ""
                      }
                      onChange={(e) => {
                        const v = e.target.value;
                        void handleOverride(
                          row,
                          v === "" ? null : (v as "BILLING_BABA" | "NAZDIKWALA"),
                        );
                      }}
                    >
                      <option value="">Inherit default</option>
                      <option value="BILLING_BABA">Billing Baba</option>
                      <option value="NAZDIKWALA">Gloxal</option>
                    </select>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </Panel>
  );
}