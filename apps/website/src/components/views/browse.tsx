'use client';

/* Categories, services, food, jobs, events and Buy / Sell. */
import Link from 'next/link';
import { CalendarDays, Heart, MapPin, Phone, Share2 } from 'lucide-react';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { label, rupees, shortDate } from '@/lib/format';
import { useLocation } from '@/lib/location';
import { useNear } from '@/lib/near';
import { RadiusBar, SaveLimitDialog, UpgradeCard } from '../shop/premium';
import { shareLink } from '../shop/shop-qr';
import { FREE_SAVE_LIMIT, usePremium } from '@/lib/premium';
import { toggleSaved, useWishlist } from '@/lib/wishlist';
import type { Category, EventItem, Job, Listing, Shop } from '@/lib/types';
import { CategoryArt, CardGrid, Empty, ErrorState, GridSkeleton, NeedsLocation, Photo } from '../shop/bits';
import { ShopRow } from '../shop/cards';
import { BuyTicket } from './tickets';

export function CategoriesView() {
  const { data, error, mutate } = useSWR<{ data: Category[] }>('/categories');
  if (!data) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />;
  return (
    <div className="space-y-5">
      <h1 className="title-page">All categories</h1>
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 sm:gap-4 lg:grid-cols-4 xl:grid-cols-5">
        {data.data.map((c) => (
          <Link key={c.id} href={`/shops/?category=${c.slug}`} className="group block overflow-hidden rounded-2xl text-sm shadow-sm transition-shadow hover:shadow-lg sm:text-base">
            <CategoryArt name={c.name} src={c.imageUrl} sizes="(max-width: 640px) 50vw, 320px" className="aspect-square" />
          </Link>
        ))}
      </div>
    </div>
  );
}

export function NearbyShopsView({ title, params, art }: { title: string; params: Record<string, string>; art: 'service' | 'dining' }) {
  const { data, error, mutate, place, located } = useNear<{ vendors: Shop[] }>('/discovery', { ...params, limit: 50 });
  return (
    <div className="space-y-4">
      <h1 className="title-page">{title}</h1>
      <RadiusBar />
      {!located || (place && !data && !error) ? (
        <GridSkeleton />
      ) : !place ? (
        <NeedsLocation />
      ) : error && !data ? (
        <ErrorState message={error.message} retry={() => mutate()} />
      ) : !data?.vendors.length ? (
        <Empty art={art} title="Nothing nearby yet" text="Try another area." />
      ) : (
        <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">{data.vendors.map((s) => <ShopRow key={s.id} shop={s} />)}</div>
      )}
      <UpgradeCard />
    </div>
  );
}

export function JobsView() {
  const { requireAuth } = useAuth();
  const { data, error, mutate } = useNear<{ data: Job[] }>('/jobs');
  const fallback = useSWR<{ data: Job[] }>('/jobs');
  const jobs = (data ?? fallback.data)?.data;
  const apply = (id: string) =>
    requireAuth(() =>
      api(`/jobs/${id}/applications`, { method: 'POST', body: {} }).then(() => toast.success('Application sent'), (e) => toast.error(e.message)),
    );
  if (!jobs) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />;
  return (
    <div className="space-y-4">
      <h1 className="title-page">Jobs near you</h1>
      {!jobs.length && <Empty art="service" title="No openings right now" />}
      <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">
        {jobs.map((job) => (
          <article key={job.id} className="surface space-y-2 p-4">
            <div className="flex gap-3">
              <Photo src={job.vendor.imageUrl} alt="" className="size-12 shrink-0 rounded-lg" sizes="48px" />
              <div className="min-w-0">
                <h2 className="title-card">{job.title}</h2>
                <Link href={`/shops/${job.vendor.id}/`} className="text-sm text-muted-foreground">{job.vendor.name}</Link>
              </div>
            </div>
            <p className="text-sm">{job.description}</p>
            <p className="text-xs text-muted-foreground">
              {[job.employmentType && label(job.employmentType), job.location, job.salaryMinMinor && `${rupees(job.salaryMinMinor)}${job.salaryMaxMinor ? ` – ${rupees(job.salaryMaxMinor)}` : ''} / month`].filter(Boolean).join(' • ')}
            </p>
            <div className="flex gap-2">
              <Button size="sm" onClick={() => apply(job.id)}>Apply</Button>
              {job.vendor.phone && <Button asChild size="sm" variant="outline"><a href={`tel:${job.vendor.phone}`}><Phone /> Call</a></Button>}
            </div>
          </article>
        ))}
      </div>
    </div>
  );
}

function SaveEvent({ event }: { event: EventItem }) {
  const wishlist = useWishlist();
  const { isPremium } = usePremium();
  const [full, setFull] = useState(false);
  const saved = wishlist.some((x) => x.id === event.id);
  const toggle = () => {
    if (!saved && !isPremium && wishlist.filter((x) => x.kind === 'event').length >= FREE_SAVE_LIMIT) return setFull(true);
    toggleSaved({ kind: 'event', id: event.id, name: event.title, imageUrl: event.imageUrl ?? null, priceMinor: event.ticketPriceMinor });
  };
  return (
    <>
      <Button variant="outline" size="sm" aria-pressed={saved} onClick={toggle}>
        <Heart className={saved ? 'fill-destructive text-destructive' : undefined} /> {saved ? 'Saved' : 'Save'}
      </Button>
      <SaveLimitDialog open={full} onClose={() => setFull(false)} kind="events" />
    </>
  );
}

export function EventsView() {
  const { data, error, mutate } = useSWR<{ data: EventItem[] }>('/events');
  const [now] = useState(() => Date.now());
  const { place } = useLocation();
  if (!data) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />;
  // Closest first: the list covers every city.
  const far = (e: EventItem) =>
    place && e.latitude != null && e.longitude != null ? Math.hypot(e.latitude - place.lat, e.longitude - place.lng) : Infinity;
  const upcoming = data.data.filter((e) => new Date(e.startsAt).getTime() > now).sort((a, b) => far(a) - far(b) || 0);
  return (
    <div className="space-y-4">
      <h1 className="title-page">Events</h1>
      {!upcoming.length && <Empty art="service" title="No upcoming events" />}
      <div className="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-3">
        {upcoming.map((e) => (
          <article key={e.id} className="surface space-y-2 overflow-hidden p-4">
            {e.imageUrl && <Photo src={e.imageUrl} alt="" className="-mx-4 -mt-4 aspect-video" sizes="420px" />}
            <h2 className="title-card">{e.title}</h2>
            <p className="text-sm text-muted-foreground">{e.description}</p>
            <p className="flex items-center gap-2 text-sm"><CalendarDays className="size-4" />{shortDate(e.startsAt)}</p>
            <p className="flex items-center gap-2 text-sm"><MapPin className="size-4" />{e.venueName}, {e.address}</p>
            <p className="font-bold">{e.ticketPriceMinor ? rupees(e.ticketPriceMinor) : 'Free entry'}</p>
            <div className="flex flex-wrap gap-2">
              <SaveEvent event={e} />
              <Button variant="outline" size="sm" onClick={() => shareLink(e.title, `${location.origin}/events/`)}><Share2 /> Share</Button>
            </div>
            <BuyTicket eventId={e.id} priceMinor={e.ticketPriceMinor} />
          </article>
        ))}
      </div>
    </div>
  );
}

export function BuySellView() {
  const { data, error, mutate, place, located } = useNear<{ data: Listing[] }>('/listings');
  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h1 className="title-page">Buy & Sell near you</h1>
        <div className="flex gap-2">
          <Button asChild variant="outline"><Link href="/buy-sell/mine/">My ads</Link></Button>
          <Button asChild><Link href="/buy-sell/new/">Post an ad</Link></Button>
        </div>
      </div>
      {!located || (place && !data && !error) ? (
        <GridSkeleton />
      ) : !place ? (
        <NeedsLocation />
      ) : error && !data ? (
        <ErrorState message={error.message} retry={() => mutate()} />
      ) : !data?.data.length ? (
        <Empty art="buy-and-sell" title="No ads nearby yet" text="Be the first to post one." />
      ) : (
        <CardGrid>
          {data.data.map((ad) => (
            <Link key={ad.id} href={`/b/${ad.shortCode}/`} className="surface overflow-hidden hover:shadow-md">
              <Photo src={ad.images[0]} alt={ad.title} className="aspect-square" />
              <div className="space-y-1 p-3">
                <p className="font-bold">{ad.isFree ? 'Free' : `₹${ad.price.toLocaleString('en-IN')}`}</p>
                <h2 className="line-clamp-2 text-sm">{ad.title}</h2>
                <p className="truncate text-xs text-muted-foreground">{ad.locality}</p>
              </div>
            </Link>
          ))}
        </CardGrid>
      )}
    </div>
  );
}
