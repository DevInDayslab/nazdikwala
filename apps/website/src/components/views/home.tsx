'use client';

import Link from 'next/link';
import useSWR from 'swr';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { useNear } from '@/lib/near';
import { Banners } from '../shop/banners';
import { Sponsored } from '../shop/ads';
import { RadiusBar } from '../shop/premium';
import type { Category, Product, Shop } from '@/lib/types';
import { CategoryArt, CardGrid, Empty, ErrorState, GridSkeleton, NeedsLocation, Photo, SectionHeader } from '../shop/bits';
import { ProductCard, ShopCard, ShopRow } from '../shop/cards';

type Discovery = { vendors: Shop[]; sponsored: Shop[]; total: number };
type Feed = { items: { type: string; id: string; product?: Product; shop: Shop }[] };

export function CategoryStrip({ selected, onSelect }: { selected?: string; onSelect?: (slug: string) => void }) {
  const { data } = useSWR<{ data: Category[] }>('/categories');
  if (!data) return <Skeleton className="h-36 w-full sm:h-44" />;
  return (
    <div className="no-scrollbar flex gap-2 overflow-x-auto sm:gap-3">
      {data.data.map((c) => {
        const body = <CategoryArt name={c.name} src={c.imageUrl} sizes="160px" className="aspect-[4/5]" />;
        const style = `group block w-28 shrink-0 overflow-hidden rounded-xl text-xs shadow-sm transition-shadow hover:shadow-md sm:w-36 sm:text-sm ${selected === c.slug ? 'ring-[3px] ring-inset ring-brand [&>span]:scale-[0.94] [&>span]:overflow-hidden [&>span]:rounded-lg' : ''}`;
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
      <RadiusBar />
      <Sponsored placement="home" />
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
