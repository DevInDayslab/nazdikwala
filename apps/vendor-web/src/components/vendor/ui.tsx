"use client";

import { ArrowLeft } from "lucide-react";
import Link from "next/link";
import { usePathname } from "next/navigation";

import { PageHeaderToolbar } from "@/components/vendor/page-header-toolbar";
import {
  ContentLoadingSkeleton,
  DashboardLoadingSkeleton,
  DetailLoadingSkeleton,
  FormLoadingSkeleton,
  IntegrationLoadingSkeleton,
  TableLoadingSkeleton,
} from "@/components/vendor/loading-skeletons";
import {
  loadingVariantForPath,
  type LoadingVariant,
} from "@/lib/loading-variant";

export function PageBackNav({
  href,
  label = "Back",
}: {
  href: string;
  label?: string;
}) {
  return (
    <Link className="page-back-link" href={href}>
      <ArrowLeft aria-hidden size={16} strokeWidth={1.75} />
      <span>{label}</span>
    </Link>
  );
}

export function PageHeader({
  title,
  description,
  action,
  showToolbar = true,
}: {
  title: string;
  description?: string;
  action?: React.ReactNode;
  showToolbar?: boolean;
}) {
  const end = action || showToolbar;
  return (
    <header className="page-header">
      <div className="page-header-copy">
        <h1>{title}</h1>
        {description ? <p className="page-header-description muted">{description}</p> : null}
      </div>
      {end ? (
        <div className="page-header-end">
          {action ? <div className="page-header-custom">{action}</div> : null}
          {showToolbar ? <PageHeaderToolbar /> : null}
        </div>
      ) : null}
    </header>
  );
}

export function StatCard({
  label,
  value,
  href,
}: {
  label: string;
  value: string | number;
  href?: string;
}) {
  const inner = (
    <>
      <p className="muted small">{label}</p>
      <p className="stat-value">{value}</p>
    </>
  );
  if (href) {
    return (
      <Link className="stat-card" href={href}>
        {inner}
      </Link>
    );
  }
  return <article className="stat-card">{inner}</article>;
}

export function InlineSpinner({ size = "md" }: { size?: "sm" | "md" | "lg" }) {
  return (
    <span
      aria-hidden
      className={
        size === "lg"
          ? "inline-spinner inline-spinner-lg"
          : size === "sm"
            ? "inline-spinner inline-spinner-sm"
            : "inline-spinner"
      }
    />
  );
}

type BusyButtonLabelProps = {
  busy: boolean;
  label: string;
  busyLabel: string;
};

export function BusyButtonLabel({
  busy,
  label,
  busyLabel,
}: BusyButtonLabelProps) {
  if (!busy) return <>{label}</>;
  return (
    <>
      <InlineSpinner size="sm" />
      {busyLabel}
    </>
  );
}

export function IntegrationProgressBanner({
  message,
}: {
  message: string;
}) {
  return (
    <div
      aria-live="polite"
      className="integration-progress-banner"
      role="status"
    >
      <InlineSpinner />
      <span>{message}</span>
    </div>
  );
}

export function PanelBusyOverlay({ message }: { message: string }) {
  return (
    <div aria-live="polite" className="panel-busy-overlay" role="status">
      <InlineSpinner size="lg" />
      <p>{message}</p>
    </div>
  );
}

function TablePageSkeleton({ tabs = false }: { tabs?: boolean }) {
  return (
    <div className="skeleton-page skeleton-page--table">
      <header className="skeleton-page-header">
        <div>
          <span aria-hidden className="skeleton-bar skeleton-page-title" />
          <span aria-hidden className="skeleton-bar skeleton-page-subtitle" />
        </div>
        <HiddenToolbar />
      </header>
      {tabs ? (
        <div className="skeleton-tab-row">
          {Array.from({ length: 6 }, (_, i) => (
            <span aria-hidden className="skeleton-block skeleton-tab" key={i} />
          ))}
        </div>
      ) : null}
      <section className="panel skeleton-panel">
        <TableLoadingSkeleton />
      </section>
    </div>
  );
}

function HiddenToolbar() {
  return (
    <div aria-hidden className="skeleton-toolbar skeleton-toolbar--page">
      <span className="skeleton-block skeleton-icon-btn" />
    </div>
  );
}

function LoadingBody({
  variant,
  embedded,
}: {
  variant: LoadingVariant;
  embedded: boolean;
}) {
  if (embedded) {
    return <TableLoadingSkeleton />;
  }
  switch (variant) {
    case "dashboard":
      return <DashboardLoadingSkeleton />;
    case "integration":
      return <IntegrationLoadingSkeleton />;
    case "table":
      return <TablePageSkeleton tabs />;
    case "detail":
      return <DetailLoadingSkeleton />;
    case "form":
      return (
        <div className="skeleton-page skeleton-page--form">
          <header className="skeleton-page-header">
            <div>
              <span aria-hidden className="skeleton-bar skeleton-page-title" />
              <span aria-hidden className="skeleton-bar skeleton-page-subtitle" />
            </div>
            <HiddenToolbar />
          </header>
          <FormLoadingSkeleton />
        </div>
      );
    default:
      return <ContentLoadingSkeleton />;
  }
}

export function LoadingState({
  variant,
  embedded = false,
}: {
  variant?: LoadingVariant;
  embedded?: boolean;
} = {}) {
  const pathname = usePathname();
  const resolved = variant ?? loadingVariantForPath(pathname ?? "/");

  return (
    <div
      aria-busy="true"
      className={embedded ? "skeleton-embedded" : "skeleton-root"}
      role="status"
    >
      <span className="visually-hidden">Loading</span>
      <LoadingBody embedded={embedded} variant={resolved} />
    </div>
  );
}

export function EmptyState({ label = "No records found." }: { label?: string }) {
  return <p className="muted state-message">{label}</p>;
}

export function ErrorState({ message }: { message: string }) {
  return <p className="form-error state-message">{message}</p>;
}

export function Panel({
  title,
  children,
  action,
  className,
}: {
  title?: string;
  children: React.ReactNode;
  action?: React.ReactNode;
  className?: string;
}) {
  return (
    <section className={className ? `panel ${className}` : "panel"}>
      {title ? (
        <div className="panel-header">
          <h2>{title}</h2>
          {action}
        </div>
      ) : null}
      {children}
    </section>
  );
}

export function StatusBadge({ value }: { value: string }) {
  const normalized = value.toLowerCase().replace(/_/g, "-");
  return <span className={`badge badge-${normalized}`}>{value}</span>;
}

export function ToggleSwitch({
  checked,
  disabled,
  label,
  onChange,
}: {
  checked: boolean;
  disabled?: boolean;
  label: string;
  onChange: (next: boolean) => void;
}) {
  return (
    <button
      aria-checked={checked}
      aria-label={label}
      className={`toggle-switch${checked ? " toggle-switch--on" : ""}`}
      disabled={disabled}
      onClick={() => onChange(!checked)}
      role="switch"
      type="button"
    >
      <span aria-hidden className="toggle-switch-thumb" />
    </button>
  );
}

export function formatMinor(amount: number | string | null | undefined) {
  const value = Number(amount ?? 0);
  if (Number.isNaN(value)) return "₹0";
  return new Intl.NumberFormat("en-IN", {
    style: "currency",
    currency: "INR",
    maximumFractionDigits: 2,
  }).format(value / 100);
}

export function formatDate(value: string | null | undefined) {
  if (!value) return "—";
  return new Date(value).toLocaleString("en-IN", {
    dateStyle: "medium",
    timeStyle: "short",
  });
}

export function asRecord(value: unknown): Record<string, unknown> | null {
  return value && typeof value === "object"
    ? (value as Record<string, unknown>)
    : null;
}

export function asString(value: unknown, fallback = "") {
  return typeof value === "string" ? value : fallback;
}

export function asNumber(value: unknown, fallback = 0) {
  return typeof value === "number" ? value : fallback;
}

export function asArray(value: unknown): unknown[] {
  return Array.isArray(value) ? value : [];
}
