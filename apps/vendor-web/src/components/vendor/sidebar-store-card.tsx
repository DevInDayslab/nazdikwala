"use client";

import { MediaThumb } from "@/components/vendor/media-thumb";
import type { VendorProfile } from "@/lib/types";
import { vendorDisplayInitials } from "@/lib/vendor-home";

type SidebarStoreCardProps = {
  vendor: VendorProfile | null;
};

export function SidebarStoreCard({ vendor }: SidebarStoreCardProps) {
  const shopName = vendor?.name?.trim() || "Your store";
  const shopId = vendor?.nazdikwalaId?.trim();
  const initials = vendorDisplayInitials(shopName);
  const verified = Boolean(
    vendor?.isVerified || vendor?.verificationStatus === "VERIFIED",
  );

  return (
    <article className="sidebar-store-card">
      <MediaThumb
        className="sidebar-store-thumb"
        fallback="initials"
        imageUrl={vendor?.imageUrl}
        initials={initials}
      />
      <div className="sidebar-store-meta">
        <strong>{shopName}</strong>
        {shopId ? <span>{shopId}</span> : null}
        {verified ? (
          <span className="sidebar-store-verified">Verified Vendor</span>
        ) : null}
      </div>
    </article>
  );
}
