"use client";

import Link from "next/link";
import styles from "./ui.module.css";

export function PageHeader({
  title,
  description,
  actions,
}: {
  title: string;
  description?: string;
  actions?: React.ReactNode;
}) {
  return (
    <div className={styles.pageHeader}>
      <div>
        <h1>{title}</h1>
        {description ? <p>{description}</p> : null}
      </div>
      {actions}
    </div>
  );
}

export function StatCard({ label, value }: { label: string; value: string | number }) {
  return (
    <div className={styles.statCard}>
      <div className={styles.statLabel}>{label}</div>
      <div className={styles.statValue}>{value}</div>
    </div>
  );
}

export function StatusBadge({ status }: { status: string }) {
  const normalized = status.toLowerCase();
  let className = styles.badgeNeutral;
  if (
    ["verified", "active", "completed", "resolved", "captured", "delivered"].some(
      (s) => normalized.includes(s),
    )
  ) {
    className = styles.badgeSuccess;
  } else if (
    ["pending", "disputed", "reviewing", "paused"].some((s) =>
      normalized.includes(s),
    )
  ) {
    className = styles.badgeWarning;
  } else if (
    ["rejected", "suspended", "cancelled", "failed", "blocked", "expired"].some(
      (s) => normalized.includes(s),
    )
  ) {
    className = styles.badgeDanger;
  }
  return <span className={`${styles.badge} ${className}`}>{status}</span>;
}

export function LoadingBlock({ message = "Loading…" }: { message?: string }) {
  return <div className={styles.loadingBlock}>{message}</div>;
}

export function ErrorBlock({ message }: { message: string }) {
  return <div className={styles.error}>{message}</div>;
}

export function EmptyBlock({ message }: { message: string }) {
  return <div className={styles.empty}>{message}</div>;
}

export function DataTable({
  columns,
  rows,
  rowKey,
}: {
  columns: Array<{
    key: string;
    header: string;
    render?: (row: Record<string, unknown>) => React.ReactNode;
  }>;
  rows: Array<Record<string, unknown>>;
  rowKey: (row: Record<string, unknown>) => string;
}) {
  if (rows.length === 0) {
    return <EmptyBlock message="No records found." />;
  }
  return (
    <div className={styles.tableWrap}>
      <table className={styles.table}>
        <thead>
          <tr>
            {columns.map((column) => (
              <th key={column.key}>{column.header}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={rowKey(row)}>
              {columns.map((column) => (
                <td key={column.key}>
                  {column.render
                    ? column.render(row)
                    : String(row[column.key] ?? "—")}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

export function PaginationBar({
  offset,
  limit,
  total,
  onPageChange,
}: {
  offset: number;
  limit: number;
  total?: number;
  onPageChange: (nextOffset: number) => void;
}) {
  const start = offset + 1;
  const end = offset + limit;
  return (
    <div className={styles.pagination}>
      <span>
        Showing {start}
        {total != null ? `–${Math.min(end, total)} of ${total}` : `+`}
      </span>
      <div style={{ display: "flex", gap: 8 }}>
        <button
          type="button"
          className={styles.btnGhost}
          disabled={offset <= 0}
          onClick={() => onPageChange(Math.max(0, offset - limit))}
        >
          Previous
        </button>
        <button
          type="button"
          className={styles.btnGhost}
          disabled={total != null ? offset + limit >= total : false}
          onClick={() => onPageChange(offset + limit)}
        >
          Next
        </button>
      </div>
    </div>
  );
}

export function DetailLink({
  href,
  children,
}: {
  href: string;
  children: React.ReactNode;
}) {
  return (
    <Link href={href} className={styles.linkBtn}>
      {children}
    </Link>
  );
}

export { styles as uiStyles };
