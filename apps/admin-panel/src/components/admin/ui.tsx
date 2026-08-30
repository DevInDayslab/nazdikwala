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

export function StatCard({ label, value }: { label: string; value: string | number }) {
  return (
    <article className="stat-card">
      <p className="muted small">{label}</p>
      <p className="stat-value">{value}</p>
    </article>
  );
}

export function LoadingState({ label = "Loading…" }: { label?: string }) {
  return <p className="muted state-message">{label}</p>;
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
