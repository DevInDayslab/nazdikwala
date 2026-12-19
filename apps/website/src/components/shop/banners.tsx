'use client';

/* The home carousel, filled as in the app: paid vendor banners first, then Gloxal's own up to four in all. */
import Image from 'next/image';
import Link from 'next/link';
import { useEffect } from 'react';
import useSWR from 'swr';
import { api } from '@/lib/api';
import { isExternal, mediaUrl } from '@/lib/format';
import { useLocation } from '@/lib/location';
import { cn } from '@/lib/utils';

const MAX_PAID = 3;
const SLIDES = 4;
// The shape every banner is designed at, so none is cropped.
const CARD = 'relative aspect-[1170/480] w-[88%] shrink-0 snap-start overflow-hidden rounded-2xl text-white sm:w-[48%] lg:w-[32%] lg:flex-1';

type Managed = { id: string; title: string; imageUrl: string; backgroundColor?: string; link?: string | null };
type Ad = {
  id: string;
  vendorId?: string;
  title?: string;
  label?: string;
  imageUrl?: string | null;
  design?: { color?: string } | null;
  vendor?: { id: string; name: string; locality?: string | null; coverImageUrl?: string | null } | null;
  product?: { id: string; imageUrl?: string | null } | null;
};
type House = { key: string; image: string; color: string; label: string; href: string | null };

const BUILT_IN: House[] = [
  { key: 'discover', image: '/img/banners/discover.png', color: '#c2410c', label: 'Discover more around you. Explore nearby', href: '/shops/' },
  { key: 'late', image: '/img/banners/late_night.png', color: '#4c1d95', label: "Late night? We're open. See late deals", href: '/shops/?lateNight=true' },
  { key: 'services', image: '/img/banners/services.png', color: '#0f766e', label: 'Services at your door. Find services', href: '/shops/' },
];

/** Admin links are app routes; the web's end in a slash. */
function webLink(link?: string | null) {
  if (!link) return null;
  if (/^https?:/.test(link)) return link;
  const [path, query] = link.replace(/^\/?/, '/').split('?');
  return `${path.replace(/\/?$/, '/')}${query ? `?${query}` : ''}`;
}

const seen = new Set<string>();

function Art({ src, fit, priority }: { src: string; fit: 'object-contain' | 'object-cover'; priority: boolean }) {
  return <Image src={src} unoptimized={isExternal(src)} alt="" fill priority={priority} sizes="(max-width: 640px) 90vw, 420px" className={fit} />;
}

export function Banners() {
  const { place } = useLocation();
  const placements = useSWR<{ data: Ad[] }>(place ? `/ads/placements/home?lat=${place.lat.toFixed(4)}&lng=${place.lng.toFixed(4)}&designed=1` : null);
  const managed = useSWR<{ data: Managed[] }>('/home-banners');

  const paid = (placements.data?.data ?? [])
    .map((ad) => ({ ad, image: mediaUrl(ad.imageUrl ?? ad.product?.imageUrl ?? ad.vendor?.coverImageUrl) }))
    .filter((p): p is { ad: Ad; image: string } => Boolean(p.image))
    .slice(0, MAX_PAID);
  const uploaded: House[] = (managed.data?.data ?? [])
    .filter((b) => mediaUrl(b.imageUrl))
    .map((b) => ({ key: b.id, image: mediaUrl(b.imageUrl)!, color: b.backgroundColor ?? '#12184a', label: b.title, href: webLink(b.link) }));
  const own = uploaded.length ? uploaded : BUILT_IN;
  const house = paid.length ? own.slice(0, SLIDES - paid.length) : own;

  useEffect(() => {
    for (const ad of placements.data?.data.slice(0, MAX_PAID) ?? []) {
      if (seen.has(ad.id)) continue;
      seen.add(ad.id);
      api(`/ads/${ad.id}/impression`, { method: 'POST' }).catch(() => {});
    }
  }, [placements.data]);

  if (!managed.data && !managed.error) return <div className={cn(CARD, 'animate-pulse bg-muted lg:max-w-[32%]')} />;

  return (
    <div className="no-scrollbar flex snap-x gap-3 overflow-x-auto">
      {paid.map(({ ad, image }, i) => {
        const label = ad.label ?? 'Sponsored';
        const headline = ad.title?.trim() || ad.vendor?.name || 'Visit our shop';
        const subtitle = ad.vendor?.locality ?? ad.vendor?.name;
        const designed = ad.design?.color;
        return (
          <Link
            key={ad.id}
            href={ad.product ? `/products/${ad.product.id}/` : `/shops/${ad.vendorId ?? ad.vendor?.id}/`}
            onClick={() => api(`/ads/${ad.id}/click`, { method: 'POST' }).catch(() => {})}
            aria-label={`${label}. ${headline}`}
            className={cn(CARD, 'bg-primary')}
            style={designed ? { backgroundColor: designed } : undefined}
          >
            <Art src={image} fit={designed ? 'object-contain' : 'object-cover'} priority={i === 0} />
            {designed ? (
              <span className="absolute bottom-2 right-2 rounded-full bg-black/45 px-2 py-0.5 text-[10px] font-bold">{label}</span>
            ) : (
              <span className="absolute inset-0 flex flex-col items-start gap-1.5 bg-gradient-to-br from-black/30 to-black/70 p-4">
                <span className="rounded-full bg-white px-2.5 py-1 text-[10px] font-extrabold text-primary">{label}</span>
                <span className="line-clamp-2 text-lg font-extrabold leading-tight">{headline}</span>
                {subtitle && <span className="line-clamp-1 text-xs text-white/75">{subtitle}</span>}
              </span>
            )}
          </Link>
        );
      })}
      {house.map((slide, i) => {
        const art = <Art src={slide.image} fit="object-contain" priority={!paid.length && i === 0} />;
        return slide.href ? (
          <Link key={slide.key} href={slide.href} aria-label={slide.label} className={CARD} style={{ backgroundColor: slide.color }}>{art}</Link>
        ) : (
          <div key={slide.key} role="img" aria-label={slide.label} className={CARD} style={{ backgroundColor: slide.color }}>{art}</div>
        );
      })}
    </div>
  );
}
