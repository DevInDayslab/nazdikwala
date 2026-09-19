"use client";

import Link from "next/link";

export function PageHeader({
  title,
  description,
  action,
}: {
  title: string;
  description?: string;
  action?: React.ReactNode;
}) {
  return (
    <header className="page-header">
      <div>
        <h1>{title}</h1>
        {description ? <p className="muted">{description}</p> : null}
      </div>
      {action ? <div>{action}</div> : null}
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

export function LoadingState() {
  return (
    <div aria-busy="true" className="placeholder-state" role="status">
      <span className="visually-hidden">Loading</span>
      <section className="stat-grid">
        {Array.from({ length: 4 }, (_, i) => (
          <article className="stat-card" key={i}>
            <span className="placeholder-bar placeholder-bar-sm" />
            <span className="placeholder-bar placeholder-bar-value" />
          </article>
        ))}
      </section>
      <section className="panel">
        <span className="placeholder-bar placeholder-bar-md" />
      </section>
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
}: {
  title?: string;
  children: React.ReactNode;
  action?: React.ReactNode;
}) {
  return (
    <section className="panel">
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
