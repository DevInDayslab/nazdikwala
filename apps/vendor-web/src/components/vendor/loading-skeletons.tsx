function SkeletonBar({
  className = "",
  wide,
}: {
  className?: string;
  wide?: boolean;
}) {
  return (
    <span
      aria-hidden
      className={[
        "skeleton-bar",
        wide ? "skeleton-bar-wide" : "",
        className,
      ]
        .filter(Boolean)
        .join(" ")}
    />
  );
}

function SkeletonBlock({ className }: { className: string }) {
  return <span aria-hidden className={`skeleton-block ${className}`} />;
}

export function DashboardLoadingSkeleton() {
  return (
    <div className="skeleton-page skeleton-page--dashboard">
      <header className="skeleton-page-header">
        <div>
          <SkeletonBar className="skeleton-page-title" />
          <SkeletonBar className="skeleton-page-subtitle" />
        </div>
        <div className="skeleton-toolbar">
          <SkeletonBlock className="skeleton-chip" />
          <SkeletonBlock className="skeleton-chip" />
          <SkeletonBlock className="skeleton-chip" />
        </div>
      </header>
      <section className="stat-grid skeleton-stat-grid">
        {Array.from({ length: 4 }, (_, i) => (
          <article className="stat-card skeleton-stat-card" key={i}>
            <SkeletonBar className="skeleton-stat-label" />
            <SkeletonBar className="skeleton-stat-value" wide />
          </article>
        ))}
      </section>
      <section className="panel skeleton-panel">
        <SkeletonBar className="skeleton-panel-title" />
        <TableLoadingSkeleton rows={5} />
      </section>
    </div>
  );
}

export function IntegrationLoadingSkeleton() {
  return (
    <div className="integration-page skeleton-page skeleton-page--integration">
      <article className="integration-product-card skeleton-card">
        <div className="integration-product-copy">
          <SkeletonBar className="skeleton-line-md" />
          <SkeletonBar className="skeleton-line-lg" />
        </div>
        <div className="integration-product-toolbar skeleton-product-actions">
          <SkeletonBlock className="skeleton-action-btn" />
          <SkeletonBlock className="skeleton-action-btn" />
        </div>
      </article>

      <article className="integration-status-card skeleton-card">
        <header className="integration-status-banner skeleton-banner">
          <SkeletonBlock className="skeleton-circle" />
          <div className="skeleton-lines">
            <SkeletonBar className="skeleton-line-sm" />
            <SkeletonBar className="skeleton-line-lg" />
          </div>
        </header>
        <div className="integration-status-meta skeleton-status-meta">
          <div className="integration-status-vendor">
            <SkeletonBlock className="skeleton-vendor-photo" />
            <div className="skeleton-lines">
              <SkeletonBar className="skeleton-line-md" />
              <SkeletonBar className="skeleton-line-sm" />
              <SkeletonBlock className="skeleton-pill" />
            </div>
          </div>
          {Array.from({ length: 3 }, (_, i) => (
            <div className="integration-meta-stat skeleton-meta-stat" key={i}>
              <SkeletonBlock className="skeleton-meta-icon" />
              <SkeletonBar className="skeleton-line-xs" />
              <SkeletonBar className="skeleton-line-sm" />
            </div>
          ))}
        </div>
      </article>

      <section className="integration-capabilities-section skeleton-card">
        <header className="integration-section-heading">
          <SkeletonBlock className="skeleton-section-icon" />
          <SkeletonBar className="skeleton-line-md" />
        </header>
        <div className="integration-capability-grid">
          {Array.from({ length: 4 }, (_, i) => (
            <article className="integration-capability-card skeleton-capability" key={i}>
              <div className="integration-capability-top">
                <SkeletonBlock className="skeleton-capability-icon" />
                <SkeletonBlock className="skeleton-pill skeleton-pill-sm" />
              </div>
              <SkeletonBar className="skeleton-line-sm" />
            </article>
          ))}
        </div>
      </section>

      <div className="integration-connected-actions skeleton-product-actions">
        <span className="skeleton-block skeleton-action-btn" />
        <span className="skeleton-block skeleton-action-btn" />
      </div>
    </div>
  );
}

export function TableLoadingSkeleton({ rows = 6 }: { rows?: number }) {
  return (
    <div className="skeleton-table">
      <div className="skeleton-table-head" role="presentation">
        {Array.from({ length: 5 }, (_, i) => (
          <SkeletonBar className="skeleton-table-th" key={i} />
        ))}
      </div>
      {Array.from({ length: rows }, (_, row) => (
        <div className="skeleton-table-row" key={row}>
          {Array.from({ length: 5 }, (_, col) => (
            <SkeletonBar
              className={
                col === 4 ? "skeleton-table-cell skeleton-table-cell-action" : "skeleton-table-cell"
              }
              key={col}
            />
          ))}
        </div>
      ))}
    </div>
  );
}

export function ContentLoadingSkeleton() {
  return (
    <div className="skeleton-page skeleton-page--content">
      <section className="panel skeleton-panel">
        <SkeletonBar className="skeleton-panel-title" />
        <SkeletonBar className="skeleton-line-lg" wide />
        <SkeletonBar className="skeleton-line-lg" wide />
        <SkeletonBar className="skeleton-line-md" />
      </section>
    </div>
  );
}

export function FormLoadingSkeleton() {
  return (
    <div className="skeleton-page skeleton-page--form">
      <section className="panel skeleton-panel">
        <SkeletonBar className="skeleton-panel-title" />
        <div className="skeleton-form-grid">
          {Array.from({ length: 4 }, (_, i) => (
            <div className="skeleton-field" key={i}>
              <SkeletonBar className="skeleton-line-xs" />
              <SkeletonBlock className="skeleton-input" />
            </div>
          ))}
        </div>
      </section>
    </div>
  );
}

export function DetailLoadingSkeleton() {
  return (
    <div className="skeleton-page skeleton-page--detail">
      <header className="skeleton-page-header">
        <div>
          <SkeletonBar className="skeleton-page-title" />
          <SkeletonBar className="skeleton-page-subtitle" />
        </div>
      </header>
      <section className="panel skeleton-panel">
        <div className="skeleton-detail-grid">
          {Array.from({ length: 6 }, (_, i) => (
            <div className="skeleton-field" key={i}>
              <SkeletonBar className="skeleton-line-xs" />
              <SkeletonBar className="skeleton-line-md" />
            </div>
          ))}
        </div>
      </section>
      <section className="panel skeleton-panel">
        <TableLoadingSkeleton rows={3} />
      </section>
    </div>
  );
}
