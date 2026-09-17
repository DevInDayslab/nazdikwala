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
  return (
    <article className="stat-card">
      {inner}
    </article>
  );
}

function PlaceholderBar({ className = "" }: { className?: string }) {
  return <span className={`placeholder-bar ${className}`.trim()} />;
}

function TablePlaceholder({ rows = 6, cols = 5 }: { rows?: number; cols?: number }) {
  return (
    <div className="table-wrap">
      <table className="data-table placeholder-table">
        <thead>
          <tr>
            {Array.from({ length: cols }, (_, i) => (
              <th key={i}>
                <PlaceholderBar className="placeholder-bar-head" />
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {Array.from({ length: rows }, (_, row) => (
            <tr key={row}>
              {Array.from({ length: cols }, (_, col) => (
                <td key={col}>
                  <PlaceholderBar />
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function StatsPlaceholder({ count = 8 }: { count?: number }) {
  return (
    <section className="stat-grid">
      {Array.from({ length: count }, (_, i) => (
        <article className="stat-card" key={i}>
          <PlaceholderBar className="placeholder-bar-sm" />
          <PlaceholderBar className="placeholder-bar-value" />
        </article>
      ))}
    </section>
  );
}

function DetailPlaceholder({ rows = 6 }: { rows?: number }) {
  return (
    <section className="panel">
      <div className="panel-header">
        <PlaceholderBar className="placeholder-bar-md" />
      </div>
      <dl className="detail-grid">
        {Array.from({ length: rows }, (_, i) => (
          <div className="detail-row" key={i}>
            <dt>
              <PlaceholderBar className="placeholder-bar-sm" />
            </dt>
            <dd>
              <PlaceholderBar className="placeholder-bar-md" />
            </dd>
          </div>
        ))}
      </dl>
    </section>
  );
}

export function LoadingState({
  variant = "table",
}: {
  variant?: "table" | "stats" | "detail" | "dashboard";
}) {
  return (
    <div
      aria-busy="true"
      aria-live="polite"
      className="placeholder-state"
      role="status"
    >
      <span className="visually-hidden">Loading</span>
      {variant === "table" ? <TablePlaceholder /> : null}
      {variant === "stats" ? <StatsPlaceholder /> : null}
      {variant === "dashboard" ? (
        <>
          <StatsPlaceholder count={12} />
          <section className="panel">
            <div className="panel-header">
              <PlaceholderBar className="placeholder-bar-md" />
            </div>
            <TablePlaceholder rows={4} cols={5} />
          </section>
          <section className="panel">
            <div className="panel-header">
              <PlaceholderBar className="placeholder-bar-md" />
            </div>
            <TablePlaceholder rows={4} cols={4} />
          </section>
        </>
      ) : null}
      {variant === "detail" ? (
        <>
          <DetailPlaceholder />
          <section className="panel">
            <div className="panel-header">
              <PlaceholderBar className="placeholder-bar-md" />
            </div>
            <TablePlaceholder rows={4} />
          </section>
        </>
      ) : null}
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

export function Pagination({
  total,
  limit,
  offset,
  onPageChange,
}: {
  total: number;
  limit: number;
  offset: number;
  onPageChange: (offset: number) => void;
}) {
  const currentPage = Math.floor(offset / limit) + 1;
  const totalPages = Math.max(1, Math.ceil(total / limit));

  return (
    <div className="pagination">
      <p className="muted small">
        Page {currentPage} of {totalPages} ({total} total)
      </p>
      <div className="pagination-actions">
        <button
          className="secondary-button small"
          disabled={offset <= 0}
          onClick={() => onPageChange(Math.max(0, offset - limit))}
          type="button"
        >
          Previous
        </button>
        <button
          className="secondary-button small"
          disabled={offset + limit >= total}
          onClick={() => onPageChange(offset + limit)}
          type="button"
        >
          Next
        </button>
      </div>
    </div>
  );
}

export function StatusBadge({ value }: { value: string }) {
  const normalized = value.toLowerCase().replace(/_/g, "-");
  return <span className={`badge badge-${normalized}`}>{value}</span>;
}

export function DetailLink({
  href,
  children,
}: {
  href: string;
  children: React.ReactNode;
}) {
  return (
    <Link className="detail-link" href={href}>
      {children}
    </Link>
  );
}

export function formatCurrency(amount: string | number) {
  const value = Number(amount);
  if (Number.isNaN(value)) return amount;
  return new Intl.NumberFormat("en-IN", {
    style: "currency",
    currency: "INR",
    maximumFractionDigits: 2,
  }).format(value);
}

export function formatDate(value: string | null | undefined) {
  if (!value) return "—";
  return new Date(value).toLocaleString("en-IN", {
    dateStyle: "medium",
    timeStyle: "short",
  });
}
