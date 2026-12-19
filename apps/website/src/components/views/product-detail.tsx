'use client';

import Link from 'next/link';
import { Bell, ChevronDown, ChevronRight, Heart, MapPin, Navigation, PackageX, Phone, Share2, ShoppingCart, Store, Truck, Zap } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { useCart } from '@/lib/cart';
import { rupees } from '@/lib/format';
import { FREE_SAVE_LIMIT, usePremium } from '@/lib/premium';
import type { Product, ProductDetail, ShopDetail } from '@/lib/types';
import { cn } from '@/lib/utils';
import { toggleSaved, useWishlist } from '@/lib/wishlist';
import { ErrorState, GridSkeleton, Photo, Price, QuantityControl, Rating, SectionHeader } from '../shop/bits';
import { ProductCard } from '../shop/cards';
import { Gallery } from '../shop/gallery';
import { OpenInApp } from '../shop/get-app';
import { PriceHistory, type PriceHistoryData, SaveLimitDialog } from '../shop/premium';
import { shareLink } from '../shop/shop-qr';

export default function ProductDetailView({ id, initial, path }: { id: string; initial?: ProductDetail; path: string }) {
  const router = useRouter();
  const cart = useCart();
  const { requireAuth } = useAuth();
  const { isPremium } = usePremium();
  const wishlist = useWishlist();
  const [full, setFull] = useState(false);
  const [asked, setAsked] = useState(false);
  const [allHighlights, setAllHighlights] = useState(false);
  const { data: p, error, mutate } = useSWR<ProductDetail>(`/products/${id}`, { fallbackData: initial });
  const shop = useSWR<ShopDetail>(p ? `/vendors/${p.seller.shopId}` : null).data;
  const catalogue = useSWR<{ sections?: { products?: Product[] }[]; unsectionedProducts?: Product[]; products?: Product[] }>(p ? `/vendors/${p.seller.shopId}/catalogue?limit=50` : null).data;

  if (!p) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />;

  const images = [p.imageUrl, ...(p.galleryImageUrls ?? [])].filter((x, i, all): x is string => Boolean(x) && all.indexOf(x) === i);
  const line = { productId: p.id, name: p.name, imageUrl: p.imageUrl, priceMinor: p.priceMinor, mrpMinor: p.mrpMinor, vendorId: p.seller.shopId, vendorName: p.seller.name };
  const buyNow = () => {
    if (!cart.quantityOf(p.id)) cart.set(line, 1);
    router.push(`/checkout/?shop=${p.seller.shopId}`);
  };
  const off = p.mrpMinor - p.priceMinor;
  const saved = wishlist.some((x) => x.id === p.id);
  const save = () => {
    if (!saved && !isPremium && wishlist.filter((x) => x.kind !== 'event').length >= FREE_SAVE_LIMIT) return setFull(true);
    toggleSaved(p);
  };
  const notify = () =>
    requireAuth(() =>
      api(`/products/${p.id}/restock-requests`, { method: 'POST' }).then(
        () => setAsked(true),
        (e) => toast.error(e.message),
      ),
    );

  const others = (catalogue?.products ?? [...(catalogue?.sections ?? []).flatMap((x) => x.products ?? []), ...(catalogue?.unsectionedProducts ?? [])]).filter((x) => x.id !== p.id);
  const similar = others.filter((x) => x.catalogSectionId && x.catalogSectionId === p.catalogSectionId).slice(0, 10);
  const more = others.filter((x) => !similar.includes(x)).slice(0, 10);
  const directions = shop?.latitude != null ? `https://www.google.com/maps/dir/?api=1&destination=${shop.latitude},${shop.longitude}` : null;
  const highlights = p.highlights ?? [];
  const round = 'flex size-10 shrink-0 items-center justify-center rounded-full border bg-card text-primary';

  const buttons = p.isAvailable ? (
    <>
      <QuantityControl line={line} className="h-12 flex-1" />
      <Button className="h-12 flex-1" onClick={buyNow}><Zap /> Buy now</Button>
    </>
  ) : (
    <Button className="h-12 flex-1" disabled={asked} onClick={notify}><Bell /> {asked ? 'We will notify you' : 'Notify me'}</Button>
  );

  return (
    <div className="space-y-5 pb-20 md:pb-0">
      <nav aria-label="Breadcrumb" className="truncate text-xs text-muted-foreground">
        <Link href="/">Home</Link> › <Link href={`/shops/${p.seller.shopId}/`}>{p.seller.name}</Link> › {p.name}
      </nav>
      <div className="grid grid-cols-1 gap-5 md:grid-cols-2 lg:grid-cols-[minmax(0,1fr)_minmax(0,28rem)]">
        <div className="self-start md:sticky md:top-40">
          <Gallery images={images} alt={p.name} className="surface aspect-square w-full bg-card lg:aspect-[4/3]" sizes="(max-width: 768px) 100vw, 720px" contain thumbnails />
        </div>

        <div className="min-w-0 space-y-4">
          <div className="space-y-2">
            <div className="flex items-start gap-3">
              <h1 className="title-page min-w-0 flex-1 break-words">{p.name}</h1>
              <button type="button" aria-pressed={saved} aria-label={saved ? 'Remove from wishlist' : 'Save'} onClick={save} className={round}>
                <Heart className={cn('size-5', saved && 'fill-destructive text-destructive')} />
              </button>
              <button type="button" aria-label="Share" onClick={() => shareLink(p.name, `${location.origin}${path}`)} className={round}><Share2 className="size-5" /></button>
            </div>
            {(p.subtitle || p.quantityLabel) && <p className="text-muted-foreground">{p.subtitle ?? p.quantityLabel}</p>}
            <Rating value={p.rating} count={p.reviewCount} />
          </div>

          <div className="surface space-y-3 p-4">
            <Price minor={p.priceMinor} mrpMinor={p.mrpMinor} large />
            <p className="text-xs text-muted-foreground">Inclusive of all taxes</p>
            {off > 0 && <p className="rounded-lg bg-success-bg px-3 py-2 text-sm font-medium text-success">You save {rupees(off)}</p>}
            {!p.isAvailable && <p className="text-sm font-medium text-destructive">Out of stock</p>}
            {p.stockLeft != null && p.stockLeft > 0 && p.stockLeft <= 5 && <p className="text-sm font-medium text-warning">Only {p.stockLeft} left</p>}
            <div className="hidden gap-2 md:flex">{buttons}</div>
            {cart.quantityOf(p.id) > 0 && (
              <Button asChild variant="secondary" className="h-11 w-full"><Link href="/cart/"><ShoppingCart /> Go to cart</Link></Button>
            )}
          </div>

          {p.fulfillmentOptions?.length > 0 && (
            <div className="surface space-y-2 p-4">
              <h2 className="title-card">How do you want to receive your order?</h2>
              {p.fulfillmentOptions.map((f) => (
                <div key={f.type} className="flex items-center gap-3 rounded-xl border p-3">
                  {f.type.toLowerCase().includes('pickup') ? <Store aria-hidden className="size-5 text-brand" /> : <Truck aria-hidden className="size-5 text-brand" />}
                  <span className="text-sm"><b className="block">{f.title}</b><span className="text-muted-foreground">{f.subtitle}</span></span>
                </div>
              ))}
            </div>
          )}

          <div className="grid grid-cols-3 gap-2 text-center text-xs">
            <div className="surface flex flex-col items-center gap-1 p-3"><PackageX aria-hidden className="size-5 text-brand" /><b className="line-clamp-2">{p.returnPolicyLabel ?? 'Shop returns'}</b></div>
            {directions ? (
              <a href={directions} target="_blank" rel="noopener noreferrer" className="surface flex flex-col items-center gap-1 p-3 hover:border-primary/40"><Navigation aria-hidden className="size-5 text-brand" /><b>Directions</b></a>
            ) : (
              <div className="surface flex flex-col items-center gap-1 p-3"><Navigation aria-hidden className="size-5 text-muted-foreground" /><b>Directions</b></div>
            )}
            <div className="surface flex flex-col items-center gap-1 p-3"><Zap aria-hidden className="size-5 text-brand" /><b>{p.supportsDelivery ? 'Seller delivery' : 'Pickup only'}</b></div>
          </div>

          <div className="surface space-y-3 p-4">
            <Link href={`/shops/${p.seller.shopId}/`} className="flex items-center gap-3">
              <Photo src={p.seller.imageUrl} alt="" className="size-12 shrink-0 rounded-full" sizes="48px" />
              <span className="min-w-0 flex-1">
                <span className="block truncate font-semibold">{p.seller.name}</span>
                <span className="flex items-center gap-2 text-xs text-muted-foreground">
                  <Rating value={p.seller.rating} />
                  {p.seller.locality && <><MapPin className="size-3" />{p.seller.locality}</>}
                </span>
              </span>
              <ChevronRight aria-hidden className="size-4 text-muted-foreground" />
            </Link>
            <div className="flex gap-2">
              <Button asChild variant="secondary" className="flex-1"><Link href={`/shops/${p.seller.shopId}/`}>View store</Link></Button>
              {shop?.phone && <Button asChild variant="outline" className="flex-1"><a href={`tel:${shop.phone}`}><Phone /> Call seller</a></Button>}
            </div>
          </div>

          {highlights.length > 0 && (
            <details open className="surface group p-4">
              <summary className="flex cursor-pointer list-none items-center justify-between title-card">Highlights<ChevronDown aria-hidden className="size-4 transition-transform group-open:rotate-180" /></summary>
              <dl className="mt-3 divide-y text-sm">
                {(allHighlights ? highlights : highlights.slice(0, 4)).map((h) => (
                  <div key={h.label} className="flex justify-between gap-4 py-2"><dt className="text-muted-foreground">{h.label}</dt><dd className="text-right font-medium">{h.value}</dd></div>
                ))}
              </dl>
              {highlights.length > 4 && <button type="button" onClick={() => setAllHighlights((v) => !v)} className="mt-2 text-sm font-semibold text-primary">{allHighlights ? 'View less' : 'View more'}</button>}
            </details>
          )}
          {(p.description || p.information) && (
            <details open className="surface group p-4">
              <summary className="flex cursor-pointer list-none items-center justify-between title-card">Information<ChevronDown aria-hidden className="size-4 transition-transform group-open:rotate-180" /></summary>
              <div className="mt-3 space-y-2 text-sm leading-relaxed">
                {p.description && <p className="whitespace-pre-line">{p.description}</p>}
                {p.information && <p className="whitespace-pre-line text-muted-foreground">{p.information}</p>}
              </div>
            </details>
          )}
          <OpenInApp path={path} />
          <PriceHistory {...(p as PriceHistoryData)} />
        </div>
      </div>

      {[['Similar Products', similar], [`More from ${p.seller.name}`, more]].map(([title, list]) =>
        (list as Product[]).length > 0 && (
          <section key={title as string}>
            <SectionHeader title={title as string} href={`/shops/${p.seller.shopId}/`} />
            <div className="no-scrollbar flex snap-x gap-3 overflow-x-auto pb-1">
              {(list as Product[]).map((x) => <div key={x.id} className="w-40 shrink-0 snap-start sm:w-52"><ProductCard product={x} shop={{ id: p.seller.shopId, name: p.seller.name }} /></div>)}
            </div>
          </section>
        ),
      )}

      <div className="fixed inset-x-0 bottom-16 z-20 flex items-center gap-2 border-t bg-white p-3 pb-[max(0.75rem,env(safe-area-inset-bottom))] md:hidden">
        <span className="pr-1 text-lg font-bold">{rupees(p.priceMinor)}</span>
        {buttons}
      </div>
      <SaveLimitDialog open={full} onClose={() => setFull(false)} kind="products" />
    </div>
  );
}
