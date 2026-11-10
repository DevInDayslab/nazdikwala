"use client";

import { usePathname } from "next/navigation";

import {
  DashboardLoadingSkeleton,
  DetailLoadingSkeleton,
  FormLoadingSkeleton,
  IntegrationLoadingSkeleton,
  TableLoadingSkeleton,
  ContentLoadingSkeleton,
} from "@/components/vendor/loading-skeletons";
import { VENDOR_NAV_ITEMS } from "@/lib/vendor-nav";
import { loadingVariantForPath, type LoadingVariant } from "@/lib/loading-variant";

function ContentSkeleton({ variant }: { variant: LoadingVariant }) {
  switch (variant) {
    case "dashboard":
      return <DashboardLoadingSkeleton />;
    case "integration":
      return <IntegrationLoadingSkeleton />;
    case "table":
      return (
        <div className="skeleton-page">
          <header className="skeleton-page-header">
            <div>
              <SkeletonTitle />
              <SkeletonSubtitle />
            </div>
            <SkeletonToolbar />
          </header>
          <div className="skeleton-tab-row">
            {Array.from({ length: 6 }, (_, i) => (
              <span className="skeleton-block skeleton-tab" key={i} />
            ))}
          </div>
          <section className="panel skeleton-panel">
            <TableLoadingSkeleton />
          </section>
        </div>
      );
    case "detail":
      return <DetailLoadingSkeleton />;
    case "form":
      return (
        <div className="skeleton-page">
          <header className="skeleton-page-header">
            <div>
              <SkeletonTitle />
              <SkeletonSubtitle />
            </div>
          </header>
          <FormLoadingSkeleton />
        </div>
      );
    default:
      return <ContentLoadingSkeleton />;
  }
}

function SkeletonTitle() {
  return <span aria-hidden className="skeleton-bar skeleton-page-title" />;
}

function SkeletonSubtitle() {
  return <span aria-hidden className="skeleton-bar skeleton-page-subtitle" />;
}

function SkeletonToolbar() {
  return (
    <div aria-hidden className="skeleton-toolbar">
      <span className="skeleton-block skeleton-icon-btn" />
      <span className="skeleton-block skeleton-avatar" />
    </div>
  );
}

export function VendorShellSkeleton() {
  const pathname = usePathname();
  const variant = loadingVariantForPath(pathname);

  return (
    <div className="vendor-layout" aria-busy="true">
      <aside aria-hidden className="vendor-sidebar skeleton-sidebar">
        <div className="sidebar-brand">
          <p className="sidebar-logo">
            <span className="logo-nazdik">nazdik</span>
            <span className="logo-wala">wala</span>
          </p>
        </div>
        <article className="sidebar-store-card skeleton-store-card">
          <span className="skeleton-block skeleton-store-thumb" />
          <div className="sidebar-store-meta">
            <span className="skeleton-bar skeleton-line-md" />
            <span className="skeleton-bar skeleton-line-xs" />
            <span className="skeleton-block skeleton-pill" />
          </div>
        </article>
        <nav className="sidebar-nav">
          {VENDOR_NAV_ITEMS.map((item) => (
            <span className="nav-link skeleton-nav-link" key={item.href}>
              <span className="skeleton-block skeleton-nav-icon" />
              <span className="skeleton-bar skeleton-nav-label" />
            </span>
          ))}
        </nav>
        <footer className="sidebar-footer">
          <MotionlessUserCard />
        </footer>
      </aside>
      <div className="vendor-main">
        <header aria-hidden className="vendor-mobile-bar">
          <span className="skeleton-block skeleton-mobile-menu" />
          <span className="skeleton-bar skeleton-mobile-logo" />
          <div className="skeleton-toolbar skeleton-toolbar--mobile">
            <span className="skeleton-block skeleton-icon-btn" />
            <span className="skeleton-block skeleton-avatar" />
          </div>
        </header>
        <div className="vendor-content">
          <div className="vendor-page-frame">
            <span className="visually-hidden">Loading</span>
            <ContentSkeleton variant={variant} />
          </div>
        </div>
      </div>
    </div>
  );
}

function MotionlessUserCard() {
  return (
    <div className="sidebar-user-card skeleton-user-card">
      <span className="skeleton-block skeleton-avatar" />
      <div className="sidebar-user-meta">
        <span className="skeleton-bar skeleton-line-md" />
        <span className="skeleton-bar skeleton-line-xs" />
      </div>
    </div>
  );
}
