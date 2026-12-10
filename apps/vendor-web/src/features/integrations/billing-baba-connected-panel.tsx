"use client";

import type { ReactNode } from "react";
import type { LucideIcon } from "lucide-react";
import {
  Activity,
  Calendar,
  Check,
  ClipboardList,
  Layers3,
  Package,
  RefreshCw,
  Tag,
  Warehouse,
} from "lucide-react";

import { BusyButtonLabel } from "@/components/vendor/ui";
import { BillingBabaConnectedToolbar } from "@/features/integrations/billing-baba-connected-toolbar";
import { resolveMediaUrl } from "@/lib/api-client";
import {
  displayBusinessName,
  displaySyncStatus,
  type BillingBabaIntegrationStatus,
} from "@/lib/billing-baba-integration-types";
import type { VendorProfile } from "@/lib/types";
import { vendorDisplayInitials } from "@/lib/vendor-home";

const SHORT_MONTHS = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "May",
  "Jun",
  "Jul",
  "Aug",
  "Sep",
  "Oct",
  "Nov",
  "Dec",
] as const;

type MetaStatLines = { primary: string; secondary?: string };

function formatConnectedDateLines(iso: string | undefined): MetaStatLines {
  if (!iso) return { primary: "—" };
  const dt = new Date(iso);
  if (Number.isNaN(dt.getTime())) return { primary: "—" };
  return {
    primary: `${dt.getDate()} ${SHORT_MONTHS[dt.getMonth()]}`,
    secondary: String(dt.getFullYear()),
  };
}

function startOfLocalDay(date: Date): Date {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

function formatLastSyncLines(iso: string | undefined): MetaStatLines {
  if (!iso) return { primary: "Not yet" };
  const dt = new Date(iso);
  if (Number.isNaN(dt.getTime())) return { primary: "Not yet" };
  const time = dt.toLocaleTimeString(undefined, {
    hour: "2-digit",
    minute: "2-digit",
  });
  const dayDiff = Math.round(
    (startOfLocalDay(new Date()).getTime() - startOfLocalDay(dt).getTime()) /
      86_400_000,
  );
  if (dayDiff === 0) return { primary: "Today", secondary: time };
  if (dayDiff === 1) return { primary: "Yesterday", secondary: time };
  return {
    primary: `${dt.getDate()} ${SHORT_MONTHS[dt.getMonth()]}`,
    secondary: time,
  };
}

type BillingBabaConnectedPanelProps = {
  vendor: VendorProfile | null;
  status: BillingBabaIntegrationStatus;
  itemCount: number | null;
  healthy: boolean;
  busy: boolean;
  busyKind: string;
  onReconnect: () => void;
  onResync: () => void;
  onDisconnect: () => void;
  onTestConnection: () => void;
  onRotateCredentials: () => void;
  showRotate: boolean;
};

export function BillingBabaConnectedPanel({
  vendor,
  status,
  itemCount,
  healthy,
  busy,
  busyKind,
  onReconnect,
  onResync,
  onDisconnect,
  onTestConnection,
  onRotateCredentials,
  showRotate,
}: BillingBabaConnectedPanelProps) {
  const businessName = displayBusinessName(status) ?? vendor?.name ?? "Your store";
  const vendorPhoto = resolveMediaUrl(vendor?.imageUrl);
  const vendorInitials = vendorDisplayInitials(vendor?.name ?? businessName);
  const shopId = vendor?.nazdikwalaId?.trim();
  const syncLabel = healthy ? "In Sync" : displaySyncStatus(status);
  const productSynced = healthy && itemCount != null;

  return (
    <div className="integration-connected-stack">
      <article className="integration-status-card">
        <header className="integration-status-banner">
          <span aria-hidden className="integration-status-banner-icon">
            <Check size={16} strokeWidth={2.25} />
          </span>
          <div>
            <p className="integration-status-banner-title">Linked &amp; Active</p>
            <p className="integration-status-banner-subtitle">
              Your store is connected with Billing Baba.
            </p>
          </div>
        </header>

        <div className="integration-status-meta">
          <div className="integration-status-vendor">
            {vendorPhoto ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                alt=""
                className="integration-status-vendor-photo"
                src={vendorPhoto}
              />
            ) : (
              <div aria-hidden className="integration-status-vendor-photo initials">
                {vendorInitials}
              </div>
            )}
            <div>
              <p className="integration-status-vendor-name">{businessName}</p>
              {shopId ? (
                <p className="integration-status-vendor-id">{shopId}</p>
              ) : null}
              {vendor?.isVerified ? (
                <span className="integration-status-verified">Verified Vendor</span>
              ) : null}
            </div>
          </div>

          <div className="integration-status-stat-row">
            <MetaStat
              icon={Calendar}
              label="Connected On"
              lines={formatConnectedDateLines(status.linkedAt)}
            />
            <MetaStat
              icon={RefreshCw}
              label="Last Synced"
              lines={formatLastSyncLines(status.lastSyncAt)}
            />
            <MetaStat
              highlight={healthy}
              icon={Activity}
              label="Sync Status"
              lines={{ primary: syncLabel }}
            />
          </div>
        </div>
      </article>

      <section className="integration-capabilities-section">
        <header className="integration-section-heading">
          <span aria-hidden className="integration-section-icon purple">
            <Layers3 size={18} strokeWidth={1.75} />
          </span>
          <h2>Integration</h2>
        </header>
        <div className="integration-capability-grid">
          <CapabilityCard
            badge={productSynced ? "Synced" : "Pending"}
            icon={Package}
            iconClass="items"
            label="Products"
            synced={productSynced}
            trailing={
              itemCount != null ? (
                <span className="integration-capability-count">
                  {itemCount.toLocaleString()}
                </span>
              ) : null
            }
          />
          <CapabilityCard
            badge={healthy ? "Synced" : "Attention"}
            icon={Warehouse}
            iconClass="inventory"
            label="Inventory"
            synced={healthy}
          />
          <CapabilityCard
            badge={healthy ? "Synced" : "Attention"}
            icon={Tag}
            iconClass="pricing"
            label="Pricing"
            synced={healthy}
          />
          <CapabilityCard
            badge={healthy ? "Synced" : "Attention"}
            icon={ClipboardList}
            iconClass="orders"
            label="Orders"
            synced={healthy}
          />
        </div>
      </section>

      {!healthy ? (
        <>
          <p className="form-error small integration-alert">
            {status.lastError?.trim() ||
              "Link needs attention. Try reconnecting your integration."}
          </p>
          <button
            className="integration-action-btn integration-action-btn--info"
            disabled={busy}
            onClick={onReconnect}
            type="button"
          >
            <BusyButtonLabel
              busy={busyKind === "reconnect"}
              busyLabel="Reconnecting…"
              label="Reconnect"
            />
          </button>
        </>
      ) : null}

      <BillingBabaConnectedToolbar
        busyKind={busyKind}
        className="integration-connected-actions"
        isBusy={busy}
        onDisconnect={onDisconnect}
        onResync={onResync}
        onTestConnection={onTestConnection}
        onRotateCredentials={onRotateCredentials}
        showRotate={showRotate}
      />
    </div>
  );
}

function MetaStat({
  icon: Icon,
  label,
  lines,
  highlight,
}: {
  icon: LucideIcon;
  label: string;
  lines: MetaStatLines;
  highlight?: boolean;
}) {
  const valueClass = highlight
    ? "integration-meta-stat-value is-success"
    : "integration-meta-stat-value";

  return (
    <div className="integration-meta-stat integration-meta-stat--tile">
      <span className="integration-meta-stat-icon">
        <Icon size={18} strokeWidth={1.75} />
      </span>
      <p className="integration-meta-stat-label">{label}</p>
      {lines.secondary ? (
        <div className="integration-meta-stat-value-stack">
          <p className={valueClass}>{lines.primary}</p>
          <p className={`integration-meta-stat-value-sub${highlight ? " is-success" : ""}`}>
            {lines.secondary}
          </p>
        </div>
      ) : (
        <p className={valueClass}>{lines.primary}</p>
      )}
    </div>
  );
}

function CapabilityCard({
  label,
  icon: Icon,
  iconClass,
  badge,
  synced,
  trailing,
}: {
  label: string;
  icon: LucideIcon;
  iconClass: "items" | "inventory" | "pricing" | "orders";
  badge: string;
  synced: boolean;
  trailing?: ReactNode;
}) {
  return (
    <article className="integration-capability-card">
      <div className="integration-capability-top">
        <span
          aria-hidden
          className={`integration-capability-icon integration-capability-icon--${iconClass}`}
        >
          <Icon size={22} strokeWidth={1.75} />
        </span>
        <span
          className={
            synced
              ? "integration-capability-badge synced"
              : "integration-capability-badge"
          }
        >
          {badge}
        </span>
      </div>
      <div className="integration-capability-footer">
        <p className="integration-capability-label">{label}</p>
        {trailing}
      </div>
    </article>
  );
}
