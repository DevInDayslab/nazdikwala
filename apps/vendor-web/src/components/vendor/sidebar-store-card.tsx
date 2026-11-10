"use client";

import { resolveMediaUrl } from "@/lib/api-client";
import type { VendorProfile } from "@/lib/types";
import { vendorDisplayInitials } from "@/lib/vendor-home";

type SidebarStoreCardProps = {
  vendor: VendorProfile | null;
};

export function SidebarStoreCard({ vendor }: SidebarStoreCardProps) {
  const shopName = vendor?.name?.trim() || "Your store";
  const shopId = vendor?.nazdikwalaId?.trim();
  const photo = resolveMediaUrl(vendor?.imageUrl);
  const initials = vendorDisplayInitials(shopName);
  const verified = Boolean(
    vendor?.isVerified || vendor?.verificationStatus === "VERIFIED",
  );

  return (
    <article className="sidebar-store-card">
      {photo ? (
        // eslint-disable-next-line @next/next/no-img-element
        <img alt="" className="sidebar-store-thumb" src={photo} />
      ) : (
        <div aria-hidden className="sidebar-store-thumb initials">
          {initials}
        </div>
      )}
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
