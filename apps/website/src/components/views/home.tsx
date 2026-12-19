'use client';

import Image from 'next/image';
import Link from 'next/link';
import useSWR from 'swr';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { isExternal, mediaUrl } from '@/lib/format';
import { useNear } from '@/lib/near';
import type { Category, Product, Shop } from '@/lib/types';
import { CardGrid, Empty, ErrorState, GridSkeleton, NeedsLocation, Photo, SectionHeader } from '../shop/bits';
import { ProductCard, ShopCard, ShopRow } from '../shop/cards';

type Discovery = { vendors: Shop[]; sponsored: Shop[]; total: number };
type Feed = { items: { type: string; id: string; product?: Product; shop: Shop }[] };
type Banner = { id?: string; imageUrl?: string; title?: string };

export function CategoryStrip({ selected, onSelect }: { selected?: string; onSelect?: (slug: string) => void }) {
  const { data } = useSWR<{ data: Category[] }>('/categories');
  if (!data) return <Skeleton className="h-28 w-full" />;
  return (
    <div className="no-scrollbar flex gap-2 overflow-x-auto sm:gap-3">
      {data.data.map((c) => {
        const body = (
          <>
            <Photo src={c.imageUrl} alt="" className="mx-auto size-14 rounded-lg bg-transparent sm:size-16" sizes="64px" contain />
            <span className="line-clamp-2 text-xs font-medium">{c.name}</span>
          </>
        );
        const style = `surface flex w-24 shrink-0 flex-col items-center gap-1.5 p-2 text-center transition-colors hover:border-primary/40 sm:w-28 ${selected === c.slug ? 'border-brand bg-warning-bg' : ''}`;
        return onSelect ? (
          <button key={c.id} type="button" aria-pressed={selected === c.slug} className={style} onClick={() => onSelect(selected === c.slug ? '' : c.slug)}>
            {body}
          </button>
        ) : (
          <Link key={c.id} href={`/shops/?category=${c.slug}`} className={style}>
            {body}
          </Link>
        );
      })}
    </div>
  );
}

function Banners() {
  const { data } = useSWR<{ data: Banner[] }>('/home-banners');
  const banners = (data?.data ?? []).filter((b) => mediaUrl(b.imageUrl));
  if (!banners.length) return null;
  return (
    <div className="no-scrollbar flex snap-x gap-3 overflow-x-auto">
      {banners.map((b, i) => (
        <div key={b.id ?? i} className="relative aspect-[21/9] w-[88%] shrink-0 snap-start overflow-hidden rounded-xl sm:w-[48%] lg:w-[32%]">
          <Image src={mediaUrl(b.imageUrl)!} unoptimized={isExternal(mediaUrl(b.imageUrl)!)} alt={b.title ?? ''} fill priority={i === 0} sizes="(max-width: 640px) 88vw, 420px" className="object-cover" />
        </div>
      ))}
    </div>
  );
}

export default function HomeView() {
  const shops = useNear<Discovery>('/discovery');
  const feed = useNear<Feed>('/feed', { type: 'products', limit: 20 });

  const all = shops.data?.vendors ?? [];
  const topRated = [...all].filter((s) => s.rating > 0).sort((a, b) => b.rating - a.rating).slice(0, 10);
  const products = (feed.data?.items ?? []).filter((i) => i.product);

  return (
    <div className="space-y-7">
      <h1 className="sr-only">Shops, products and services near you</h1>
      <Banners />
      <section>
        <SectionHeader title="Shop by category" href="/categories/" />
        <CategoryStrip />
      </section>

      {!shops.located ? (
        <GridSkeleton />
      ) : !shops.place ? (
        <NeedsLocation />
      ) : shops.error && !shops.data ? (
        <ErrorState message={shops.error.message} retry={() => shops.mutate()} />
      ) : !shops.data ? (
        <GridSkeleton />
      ) : !all.length ? (
        <Empty art="service" title="No shops here yet" text={`We couldn’t find shops within 10 km of ${shops.place.label}. Try another area.`} />
      ) : (
        <>
          {shops.data.sponsored.length > 0 && (
            <ShopRail title="Sponsored shops" shops={shops.data.sponsored} />
          )}
          {topRated.length > 0 && <ShopRail title="Top rated near you" shops={topRated} />}
          {products.length > 0 && (
            <section>
              <SectionHeader title="Products near you" />
              <CardGrid>
                {products.map((item) => (
                  <ProductCard key={item.id} product={item.product!} shop={item.shop} />
                ))}
              </CardGrid>
            </section>
          )}
          <section>
            <SectionHeader title="All shops near you" href="/shops/" />
            <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">
              {all.slice(0, 8).map((shop) => (
                <ShopRow key={shop.id} shop={shop} />
              ))}
            </div>
            <div className="mt-4 flex justify-center">
              <Button asChild variant="outline"><Link href="/shops/">See all shops</Link></Button>
            </div>
          </section>
        </>
      )}
    </div>
  );
}

function ShopRail({ title, shops }: { title: string; shops: Shop[] }) {
  return (
    <section>
      <SectionHeader title={title} href="/shops/" />
      <div className="no-scrollbar flex snap-x gap-3 overflow-x-auto pb-1">
        {shops.map((shop) => (
          <ShopCard key={shop.id} shop={shop} className="w-[46%] shrink-0 snap-start sm:w-56" />
        ))}
      </div>
    </section>
  );
}
