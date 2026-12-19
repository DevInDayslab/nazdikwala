'use client';

/* Sponsored cards from the same ad placements the app shows. */
import Link from 'next/link';
import { useEffect } from 'react';
import useSWR from 'swr';
import { api } from '@/lib/api';
import { rupees } from '@/lib/format';
import { Photo } from './bits';

type Ad = {
  id: string;
  vendorId?: string;
  title?: string;
  label?: string;
  imageUrl?: string | null;
  distanceMeters?: number | null;
  vendor?: { id: string; name: string; locality?: string | null; imageUrl?: string | null } | null;
  product?: { id: string; name: string; priceMinor?: number; imageUrl?: string | null } | null;
};

const seen = new Set<string>();

export function Sponsored({ placement, query }: { placement: 'home' | 'search' | 'category'; query?: Record<string, string> }) {
  const { data } = useSWR<{ data: Ad[] }>(`/ads/placements/${placement}?${new URLSearchParams({ ...query, ...(placement === 'home' && { designed: '1' }) })}`);
  const ads = data?.data ?? [];
  useEffect(() => {
    for (const ad of data?.data ?? []) {
      if (seen.has(ad.id)) continue;
      seen.add(ad.id);
      api(`/ads/${ad.id}/impression`, { method: 'POST' }).catch(() => {});
    }
  }, [data]);
  if (!ads.length) return null;
  return (
    <div className="no-scrollbar flex snap-x gap-3 overflow-x-auto" aria-label="Sponsored">
      {ads.map((ad) => (
        <Link
          key={ad.id}
          href={ad.product ? `/products/${ad.product.id}/` : `/shops/${ad.vendorId ?? ad.vendor?.id}/`}
          onClick={() => api(`/ads/${ad.id}/click`, { method: 'POST' }).catch(() => {})}
          className="surface relative flex w-[85%] shrink-0 snap-start items-center gap-3 p-3 sm:w-80"
        >
          <Photo src={ad.imageUrl ?? ad.product?.imageUrl ?? ad.vendor?.imageUrl} alt="" className="size-20 shrink-0 rounded-lg" sizes="80px" />
          <span className="min-w-0 flex-1 text-sm">
            <span className="text-[11px] font-semibold uppercase text-muted-foreground">{ad.label ?? 'Sponsored'}</span>
            <span className="line-clamp-2 font-semibold text-primary">{ad.title || ad.product?.name || ad.vendor?.name}</span>
            <span className="block truncate text-xs text-muted-foreground">
              {[ad.product?.priceMinor != null && rupees(ad.product.priceMinor), ad.vendor?.name, ad.distanceMeters != null && `${(ad.distanceMeters / 1000).toFixed(1)} km`].filter(Boolean).join(' • ')}
            </span>
          </span>
        </Link>
      ))}
    </div>
  );
}
