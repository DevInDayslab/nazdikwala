'use client';

import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { Checkbox } from '@/components/ui/checkbox';
import { useNear } from '@/lib/near';
import { FREE_SHOP_LIMIT, usePremium } from '@/lib/premium';
import { Sponsored } from '../shop/ads';
import { RadiusBar, SearchPremiumCard } from '../shop/premium';
import type { Product, Shop } from '@/lib/types';
import { CardGrid, Chip, Empty, ErrorState, GridSkeleton, NeedsLocation, SectionHeader } from '../shop/bits';
import { ProductCard, ShopRow } from '../shop/cards';

type Results = { data: { products: { product: Product; vendor: Shop }[]; vendors: Shop[] } };

const options = {
  nearby: 'Within 3 km',
  open: 'Open now',
  rated: '4★ & above',
  verified: 'Verified sellers',
  offers: 'On discount',
} as const;
type Option = keyof typeof options;

export default function SearchView() {
  const q = useSearchParams().get('q')?.trim() ?? '';
  const [on, setOn] = useState<Option[]>([]);
  const has = (o: Option) => on.includes(o);
  const toggle = (o: Option) => setOn((v) => (has(o) ? v.filter((x) => x !== o) : [...v, o]));
  const { data, error, mutate, place, located, radius } = useNear<Results>(q ? '/search' : null, { q });
  const { isPremium } = usePremium();
  const trending = useSWR<{ tags: { label: string; query: string }[] }>(q ? null : '/discovery/trending');

  // Free results already stop at 1 km, so a 3 km filter would do nothing.
  const filters = (Object.keys(options) as Option[]).filter((o) => isPremium || o !== 'nearby');

  if (!q) {
    return (
      <div className="space-y-3">
        <h1 className="title-page">Search</h1>
        <p className="text-sm text-muted-foreground">Type a product, shop or service in the search bar.</p>
        <div className="flex flex-wrap gap-2">
          {trending.data?.tags.map((t) => (
            <Link key={t.query} href={`/search/?q=${encodeURIComponent(t.query)}`} className="rounded-full border bg-card px-4 py-2 text-sm">{t.label}</Link>
          ))}
        </div>
      </div>
    );
  }

  // The server does not apply the distance to search, so the free limit is applied here.
  const matches = (shop: Shop) =>
    (isPremium || shop.distanceMeters <= radius) &&
    (!has('nearby') || shop.distanceMeters <= 3000) &&
    (!has('open') || shop.isOpen) &&
    (!has('rated') || shop.rating >= 4) &&
    (!has('verified') || shop.isVerified);
  const allProducts = (data?.data.products ?? []).filter((r) => matches(r.vendor) && (!has('offers') || r.product.discountPercent > 0));
  const allShops = (data?.data.vendors ?? []).filter(matches);
  // Free results come from at most ten shops, as in the app.
  const allowed = new Set([...new Set([...allShops.map((s) => s.id), ...allProducts.map((r) => r.vendor.id)])].slice(0, isPremium ? undefined : FREE_SHOP_LIMIT));
  const products = allProducts.filter((r) => allowed.has(r.vendor.id));
  const shops = allShops.filter((s) => allowed.has(s.id));

  return (
    <div className="grid grid-cols-1 gap-5 lg:grid-cols-[240px_1fr]">
      <aside className="surface hidden h-fit space-y-3 p-4 lg:block">
        <h2 className="title-card">Filters</h2>
        {filters.map((o) => (
          <label key={o} className="flex cursor-pointer items-center gap-2 text-sm">
            <Checkbox checked={has(o)} onCheckedChange={() => toggle(o)} />
            {options[o]}
          </label>
        ))}
      </aside>
      <div className="min-w-0 space-y-5">
        <div>
          <h1 className="title-page">Results for “{q}”</h1>
          {data && <p className="text-sm text-muted-foreground">{products.length} products and {shops.length} shops near you</p>}
        </div>
        <div className="no-scrollbar flex gap-2 overflow-x-auto lg:hidden">
          {filters.map((o) => <Chip key={o} active={has(o)} onClick={() => toggle(o)}>{options[o]}</Chip>)}
        </div>
        <RadiusBar />
        <Sponsored placement="search" query={{ query: q }} />
        {!located || (place && !data && !error) ? (
          <GridSkeleton />
        ) : !place ? (
          <NeedsLocation />
        ) : error && !data ? (
          <ErrorState message={error.message} retry={() => mutate()} />
        ) : !products.length && !shops.length ? (
          <Empty title="No results" text="Try a different word or remove a filter." />
        ) : (
          <>
            {shops.length > 0 && (
              <section>
                <SectionHeader title="Shops" />
                <div className="grid grid-cols-1 gap-3 xl:grid-cols-2">{shops.map((s) => <ShopRow key={s.id} shop={s} />)}</div>
              </section>
            )}
            {products.length > 0 && (
              <section>
                <SectionHeader title="Products" />
                <CardGrid>{products.map((r) => <ProductCard key={r.product.id} product={r.product} shop={r.vendor} />)}</CardGrid>
              </section>
            )}
          </>
        )}
        {!isPremium && data && <SearchPremiumCard />}
      </div>
    </div>
  );
}
