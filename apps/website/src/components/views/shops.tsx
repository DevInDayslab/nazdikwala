'use client';

import { useRouter, useSearchParams } from 'next/navigation';
import { useState } from 'react';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useNear } from '@/lib/near';
import { RadiusBar, UpgradeCard } from '../shop/premium';
import type { Shop } from '@/lib/types';
import { Chip, Empty, ErrorState, GridSkeleton, NeedsLocation, SectionHeader } from '../shop/bits';
import { ShopRow } from '../shop/cards';
import { CategoryStrip } from './home';

const filters = {
  openNow: 'Open now',
  lateNight: 'Late night',
  topRated: 'Top rated 4★+',
  favorites: 'Wishlisted',
  offers: 'Offers',
  delivery: 'Delivers',
} as const;
type Filter = keyof typeof filters;

export default function ShopsView({ vendorKind, title = 'Shops near you' }: { vendorKind?: 'SHOP' | 'SERVICE_PROVIDER'; title?: string }) {
  const params = useSearchParams();
  const router = useRouter();
  const category = params.get('category') ?? '';
  // The home banner for late deals arrives with its filter already on.
  const [on, setOn] = useState<Filter[]>(params.get('lateNight') === 'true' ? ['lateNight'] : []);
  const [sort, setSort] = useState('recommended');
  const has = (f: Filter) => on.includes(f);

  const { data, error, mutate, place, located, radius } = useNear<{ vendors: Shop[] }>('/discovery', {
    category,
    vendorKind,
    openNow: has('openNow') || undefined,
    lateNight: has('lateNight') || undefined,
    limit: 50,
  });

  let shops = (data?.vendors ?? []).filter(
    (s) =>
      (!has('topRated') || s.rating >= 4) &&
      (!has('favorites') || s.isFavorite) &&
      (!has('offers') || s.offer) &&
      (!has('delivery') || s.supportsDelivery),
  );
  if (sort === 'distance') shops = [...shops].sort((a, b) => a.distanceMeters - b.distanceMeters);
  if (sort === 'rating') shops = [...shops].sort((a, b) => b.rating - a.rating);

  return (
    <div className="space-y-5">
      <div>
        <h1 className="title-page">{title}</h1>
        <p className="text-sm text-muted-foreground">{place ? `Within ${radius / 1000} km of ${place.label}` : 'Find the best shops around you'}</p>
      </div>
      <RadiusBar />
      <div className="no-scrollbar flex gap-2 overflow-x-auto">
        {(Object.keys(filters) as Filter[]).map((f) => (
          <Chip key={f} active={has(f)} onClick={() => setOn((v) => (has(f) ? v.filter((x) => x !== f) : [...v, f]))}>
            {filters[f]}
          </Chip>
        ))}
      </div>
      {!vendorKind && <CategoryStrip selected={category} onSelect={(slug) => router.replace(slug ? `/shops/?category=${slug}` : '/shops/', { scroll: false })} />}
      <SectionHeader title={data ? `${shops.length} result${shops.length === 1 ? '' : 's'}` : 'Results'} />
      <div className="-mt-3 flex justify-end">
        <Select value={sort} onValueChange={setSort}>
          <SelectTrigger aria-label="Sort by" className="w-44 bg-card"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value="recommended">Recommended</SelectItem>
            <SelectItem value="distance">Nearest first</SelectItem>
            <SelectItem value="rating">Highest rated</SelectItem>
          </SelectContent>
        </Select>
      </div>
      {!located || (place && !data && !error) ? (
        <GridSkeleton />
      ) : !place ? (
        <NeedsLocation />
      ) : error && !data ? (
        <ErrorState message={error.message} retry={() => mutate()} />
      ) : !shops.length ? (
        <Empty art="service" title="Nothing matches" text="Remove a filter or try another area." />
      ) : (
        <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">
          {shops.map((shop) => <ShopRow key={shop.id} shop={shop} />)}
        </div>
      )}
      <UpgradeCard />
    </div>
  );
}
