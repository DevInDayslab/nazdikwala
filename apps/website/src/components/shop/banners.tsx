'use client';

/* The home carousel: admin panel banners, or the built-in promos when there are none, as in the app. */
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight } from 'lucide-react';
import useSWR from 'swr';
import { isExternal, mediaUrl } from '@/lib/format';

type Banner = { id: string; title: string; imageUrl: string; backgroundColor?: string; link?: string | null };
type Promo = { key: string; eyebrow?: string; title: string; text?: string; cta: string; href: string | null; image: string; color: string };

const BUILT_IN: Promo[] = [
  { key: 'near', eyebrow: 'Near you', title: 'Shops around your street', text: 'Groceries, food and services', cta: 'Explore now', href: '/shops/', image: '/img/grocery-kirana.webp', color: '#1d4ed8' },
  { key: 'premium', eyebrow: 'Premium', title: 'Go beyond 1 km', text: 'Compare prices across more shops', cta: 'See plans', href: '/premium/', image: '/img/electronics-mobiles.webp', color: '#2b1b5e' },
  { key: 'sell', eyebrow: 'Buy & Sell', title: 'Sell what you do not use', text: 'Post a free ad to neighbours', cta: 'Post an ad', href: '/buy-sell/new/', image: '/img/home-decor.webp', color: '#9a3412' },
];

/** Admin links are app routes; the web's end in a slash. */
function webLink(link?: string | null) {
  if (!link) return null;
  if (/^https?:/.test(link)) return link;
  const [path, query] = link.replace(/^\/?/, '/').split('?');
  return `${path.replace(/\/?$/, '/')}${query ? `?${query}` : ''}`;
}

export function Banners() {
  const { data, error } = useSWR<{ data: Banner[] }>('/home-banners');
  if (!data && !error) return <div className="h-40 animate-pulse rounded-2xl bg-muted sm:h-44" />;
  const managed: Promo[] = (data?.data ?? [])
    .filter((b) => mediaUrl(b.imageUrl))
    .map((b) => ({ key: b.id, title: b.title, cta: 'Explore now', href: webLink(b.link), image: mediaUrl(b.imageUrl)!, color: b.backgroundColor ?? '#12184a' }));
  const promos = managed.length ? managed : BUILT_IN;

  return (
    <div className="no-scrollbar flex snap-x gap-3 overflow-x-auto">
      {promos.map((p, i) => {
        const body = (
          <>
            <div className="absolute inset-y-0 right-0 w-1/2">
              <Image src={p.image} unoptimized={isExternal(p.image)} alt="" fill priority={i === 0} sizes="240px" className="object-cover" />
              <div className="absolute inset-0" style={{ background: `linear-gradient(90deg, ${p.color}, transparent 75%)` }} />
            </div>
            <div className="relative flex h-full w-[64%] flex-col items-start justify-center gap-1 p-4 sm:p-5">
              {p.eyebrow && <span className="text-[11px] font-bold uppercase tracking-wide text-amber-300">{p.eyebrow}</span>}
              <span className="line-clamp-2 text-lg font-bold leading-tight sm:text-xl">{p.title}</span>
              {p.text && <span className="line-clamp-1 text-xs text-white/80">{p.text}</span>}
              {p.href && <span className="mt-2 inline-flex items-center gap-1 rounded-full bg-white px-4 py-1.5 text-xs font-bold text-primary">{p.cta}<ArrowRight aria-hidden className="size-3.5" /></span>}
            </div>
          </>
        );
        const card = 'relative h-40 w-[88%] shrink-0 snap-start overflow-hidden rounded-2xl text-white sm:h-44 sm:w-[48%] lg:w-[32%] lg:flex-1';
        return p.href ? (
          <Link key={p.key} href={p.href} className={card} style={{ backgroundColor: p.color }}>{body}</Link>
        ) : (
          <div key={p.key} className={card} style={{ backgroundColor: p.color }}>{body}</div>
        );
      })}
    </div>
  );
}
