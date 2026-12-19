'use client';

import { Clock, Hash, MapPin, MessageSquare, Navigation, Phone, Share2 } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { shortDate } from '@/lib/format';
import { useLocation } from '@/lib/location';
import { distanceLabel } from '@/lib/near';
import type { Product, Section, Service, ShopDetail } from '@/lib/types';
import { CardGrid, Chip, Empty, ErrorState, GridSkeleton, Photo, Rating, Verified } from '../shop/bits';
import { FavoriteButton, ProductCard } from '../shop/cards';
import { OpenInApp } from '../shop/get-app';
import { PostCard, type Post } from './explore';
import { ServiceList } from './service-list';
import { BookTable } from './table-booking';

type Review = { id: string; rating: number; comment: string | null; createdAt: string; customerName?: string; reply?: string | null };
type Reviews = { summary: { average: number; count: number; breakdown: Record<string, number> }; data: Review[] };

const days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

export async function startChat(vendorId: string) {
  return api<{ id: string }>('/conversations', { method: 'POST', body: { vendorId } });
}

export default function ShopDetailView({ id, initial, path }: { id: string; initial?: ShopDetail; path: string }) {
  const router = useRouter();
  const { place } = useLocation();
  const { requireAuth } = useAuth();
  const [section, setSection] = useState('');
  const shop = useSWR<ShopDetail>(`/vendors/${id}`, { fallbackData: initial });
  const store = useSWR<{ sections: Section[] }>(`/vendors/${id}/storefront`);
  const catalogue = useSWR<{ sections: { id: string; name: string; products: Product[] }[]; unsectionedProducts?: Product[]; products?: Product[] }>(`/vendors/${id}/catalogue?limit=50`);
  const services = useSWR<{ services: Service[] }>(`/vendors/${id}/services`);
  const posts = useSWR<{ data: Post[] }>(`/vendors/${id}/posts`);
  const reviews = useSWR<Reviews>(`/vendors/${id}/reviews`);

  const s = shop.data;
  if (!s) return shop.error ? <ErrorState message={shop.error.message} retry={() => shop.mutate()} /> : <GridSkeleton />;

  const products =
    catalogue.data?.products ??
    [...(catalogue.data?.sections ?? []).flatMap((x) => x.products ?? []), ...(catalogue.data?.unsectionedProducts ?? [])];
  const shown = section ? products.filter((p) => p.catalogSectionId === section) : products;
  const sections = (store.data?.sections ?? []).filter((x) => products.some((p) => p.catalogSectionId === x.id));
  const serviceList = services.data?.services ?? [];
  const distance = distanceLabel(place, s.latitude, s.longitude);
  const address = [s.address ?? s.locality, s.city].filter(Boolean).join(', ');
  const directions = s.latitude != null ? `https://www.google.com/maps/dir/?api=1&destination=${s.latitude},${s.longitude}` : null;
  const hasServices = serviceList.length > 0;

  const chat = () =>
    requireAuth(() =>
      startChat(s.id)
        .then((c) => router.push(`/messages/?c=${c.id}`))
        .catch((e) => toast.error(e.message)),
    );
  const share = async () => {
    const url = `${location.origin}${path}`;
    if (navigator.share) await navigator.share({ title: s.name, url }).catch(() => {});
    else {
      await navigator.clipboard.writeText(url);
      toast.success('Link copied');
    }
  };

  return (
    <div className="space-y-4">
      <div className="surface overflow-hidden">
        <div className="relative">
          <Photo src={s.coverImageUrl ?? s.imageUrl} alt="" className="h-32 sm:h-44 lg:h-52" sizes="(max-width: 1280px) 100vw, 1280px" priority />
          <FavoriteButton shopId={s.id} className="absolute right-3 top-3" />
        </div>
        <div className="flex flex-col gap-3 p-4 sm:flex-row sm:p-5">
          <Photo src={s.imageUrl} alt={`${s.name} logo`} className="-mt-14 size-24 shrink-0 rounded-xl border-4 border-white shadow-sm sm:size-28" sizes="112px" />
          <div className="min-w-0 flex-1 space-y-2">
            <div className="flex flex-wrap items-center gap-2">
              <h1 className="title-page">{s.name}</h1>
              {s.isVerified && <Verified />}
            </div>
            <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-sm text-muted-foreground">
              <Rating value={s.rating} count={s.reviewCount} />
              {distance && <span className="inline-flex items-center gap-1"><MapPin className="size-4" />{distance}</span>}
              <span className={s.isOpen ? 'font-medium text-success' : 'font-medium text-destructive'}>
                {s.isOpen ? `Open${s.openTill ? ` till ${s.openTill}` : ''}` : `Closed${s.opensAt ? ` • opens ${s.opensAt}` : ''}`}
              </span>
            </div>
            <div className="flex flex-wrap gap-2 pt-1">
              {s.phone && <Button asChild><a href={`tel:${s.phone}`}><Phone /> Call</a></Button>}
              <Button variant="secondary" onClick={chat}><MessageSquare /> Chat</Button>
              {directions && <Button asChild variant="outline"><a href={directions} target="_blank" rel="noopener noreferrer"><Navigation /> Directions</a></Button>}
              {s.supportsBooking && s.vendorKind === 'SHOP' && <BookTable shopId={s.id} name={s.name} />}
              <Button variant="outline" onClick={share}><Share2 /> Share</Button>
              <OpenInApp path={path} />
            </div>
          </div>
        </div>
      </div>

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1fr_320px]">
        <Tabs key={hasServices && !products.length ? 'services' : 'products'} defaultValue={hasServices && !products.length ? 'services' : 'products'} className="min-w-0">
          <TabsList variant="line" className="no-scrollbar mb-2 w-full justify-start gap-2 overflow-x-auto overflow-y-hidden rounded-xl border bg-card px-2 group-data-[orientation=horizontal]/tabs:h-12 [&>button]:flex-none [&>button]:px-4 [&>button]:after:bg-primary group-data-[orientation=horizontal]/tabs:[&>button]:after:bottom-[-5px] [&>button[data-state=active]]:text-primary">
            <TabsTrigger value="products">Products</TabsTrigger>
            {hasServices && <TabsTrigger value="services">Services</TabsTrigger>}
            {posts.data?.data.length ? <TabsTrigger value="posts">Posts</TabsTrigger> : null}
            <TabsTrigger value="reviews">Reviews</TabsTrigger>
            <TabsTrigger value="about">About</TabsTrigger>
          </TabsList>
          <TabsContent value="products" className="space-y-3">
            {sections.length > 1 && (
              <div className="no-scrollbar flex gap-2 overflow-x-auto">
                <Chip active={!section} onClick={() => setSection('')}>All</Chip>
                {sections.map((x) => <Chip key={x.id} active={section === x.id} onClick={() => setSection(x.id)}>{x.name}</Chip>)}
              </div>
            )}
            {!catalogue.data && !catalogue.error ? (
              <GridSkeleton />
            ) : catalogue.error && !catalogue.data ? (
              <ErrorState message={catalogue.error.message} retry={() => catalogue.mutate()} />
            ) : !shown.length ? (
              <Empty art="service" title="No products listed yet" text="Call or chat with the shop to ask what they have." />
            ) : (
              <CardGrid>{shown.map((p) => <ProductCard key={p.id} product={p} shop={{ id: s.id, name: s.name }} />)}</CardGrid>
            )}
          </TabsContent>
          {hasServices && (
            <TabsContent value="services"><ServiceList services={serviceList} /></TabsContent>
          )}
          <TabsContent value="posts" className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            {posts.data?.data.map((post) => <PostCard key={post.id} post={post} />)}
          </TabsContent>
          <TabsContent value="reviews" className="space-y-3">
            {reviews.data?.data.length ? (
              reviews.data.data.map((r) => (
                <div key={r.id} className="surface space-y-1 p-4">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-sm font-semibold">{r.customerName ?? 'Customer'}</span>
                    <span className="text-xs text-muted-foreground">{shortDate(r.createdAt)}</span>
                  </div>
                  <Rating value={r.rating} />
                  {r.comment && <p className="text-sm">{r.comment}</p>}
                </div>
              ))
            ) : (
              <Empty art="inbox" title="No reviews yet" />
            )}
          </TabsContent>
          <TabsContent value="about" className="surface space-y-2 p-4 text-sm">
            <p>{s.about ?? s.description ?? 'This shop has not added a description yet.'}</p>
          </TabsContent>
        </Tabs>

        <aside className="surface h-fit space-y-4 p-4 text-sm">
          <h2 className="title-card">Shop information</h2>
          <dl className="space-y-3">
            {address && (
              <div className="flex gap-3">
                <MapPin aria-hidden className="size-4 shrink-0 text-muted-foreground" />
                <dt className="w-20 shrink-0 text-muted-foreground">Address</dt>
                <dd>{address}</dd>
              </div>
            )}
            {s.nazdikwalaId && (
              <div className="flex gap-3">
                <Hash aria-hidden className="size-4 shrink-0 text-muted-foreground" />
                <dt className="w-20 shrink-0 text-muted-foreground">Shop ID</dt>
                <dd className="font-medium">{s.nazdikwalaId}</dd>
              </div>
            )}
          </dl>
          {s.operatingHours?.length > 0 && (
            <div>
              <p className="title-card mb-2 flex items-center gap-3 border-t pt-3"><Clock aria-hidden className="size-4 text-muted-foreground" />Timings</p>
              <dl className="space-y-0.5 text-xs">
                {s.operatingHours.map((h) => (
                  <div key={h.dayOfWeek} className="flex justify-between gap-3">
                    <dt className="text-muted-foreground">{days[h.dayOfWeek]}</dt>
                    <dd>{h.isClosed ? 'Closed' : `${h.opensAt} – ${h.closesAt}`}</dd>
                  </div>
                ))}
              </dl>
            </div>
          )}
          {s.whatsappNumber && (
            <Button asChild variant="outline" className="w-full">
              <a href={`https://wa.me/${s.whatsappNumber.replace(/\D/g, '')}`} target="_blank" rel="noopener noreferrer">WhatsApp</a>
            </Button>
          )}
        </aside>
      </div>
    </div>
  );
}
