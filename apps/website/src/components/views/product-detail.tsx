'use client';

import Link from 'next/link';
import { CircleCheck, MapPin, ShoppingCart, Store, Truck, Zap } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { Button } from '@/components/ui/button';
import { useCart } from '@/lib/cart';
import { rupees } from '@/lib/format';
import type { ProductDetail, ShopDetail } from '@/lib/types';
import { cn } from '@/lib/utils';
import { ErrorState, GridSkeleton, Photo, Price, QuantityControl, Rating } from '../shop/bits';
import { OpenInApp } from '../shop/get-app';

export default function ProductDetailView({ id, initial, path }: { id: string; initial?: ProductDetail; path: string }) {
  const router = useRouter();
  const cart = useCart();
  const { data: p, error, mutate } = useSWR<ProductDetail>(`/products/${id}`, { fallbackData: initial });
  const shop = useSWR<ShopDetail>(p ? `/vendors/${p.seller.shopId}` : null).data;
  const [active, setActive] = useState(0);

  if (!p) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton />;

  const images = [p.imageUrl, ...(p.galleryImageUrls ?? [])].filter((x, i, all): x is string => Boolean(x) && all.indexOf(x) === i);
  const line = { productId: p.id, name: p.name, imageUrl: p.imageUrl, priceMinor: p.priceMinor, mrpMinor: p.mrpMinor, vendorId: p.seller.shopId, vendorName: p.seller.name };
  const buyNow = () => {
    if (!cart.quantityOf(p.id)) cart.set(line, 1);
    router.push(`/checkout/?shop=${p.seller.shopId}`);
  };
  const saved = p.mrpMinor - p.priceMinor;

  return (
    <div className="space-y-4">
      <nav aria-label="Breadcrumb" className="truncate text-xs text-muted-foreground">
        <Link href="/">Home</Link> › <Link href={`/shops/${p.seller.shopId}/`}>{p.seller.name}</Link> › {p.name}
      </nav>
      <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-[minmax(0,5fr)_minmax(0,4fr)_320px]">
        <div className="space-y-2">
          <Photo src={images[active]} alt={p.name} className="surface aspect-square bg-card" sizes="(max-width: 768px) 100vw, 520px" priority contain />
          {images.length > 1 && (
            <div className="no-scrollbar flex gap-2 overflow-x-auto">
              {images.map((src, i) => (
                <button key={src} type="button" aria-label={`Photo ${i + 1}`} aria-pressed={i === active} onClick={() => setActive(i)} className={cn('shrink-0 rounded-lg border-2 border-transparent', i === active && 'border-primary')}>
                  <Photo src={src} alt="" className="size-16 rounded-md" sizes="64px" />
                </button>
              ))}
            </div>
          )}
        </div>

        <div className="space-y-3">
          <h1 className="title-page">{p.name}</h1>
          {(p.subtitle || p.quantityLabel) && <p className="text-muted-foreground">{p.subtitle ?? p.quantityLabel}</p>}
          <Rating value={p.rating} count={p.reviewCount} />
          {p.highlights?.length > 0 && (
            <ul className="space-y-1.5 text-sm">
              {p.highlights.map((h) => (
                <li key={h.label} className="flex gap-2"><CircleCheck className="size-4 shrink-0 text-success" />{h.label}: {h.value}</li>
              ))}
            </ul>
          )}
          {p.description && <p className="whitespace-pre-line text-sm leading-relaxed">{p.description}</p>}
          {p.information && <p className="whitespace-pre-line text-sm text-muted-foreground">{p.information}</p>}

          <div className="surface space-y-3 p-4">
            <Link href={`/shops/${p.seller.shopId}/`} className="flex items-center gap-3">
              <Photo src={p.seller.imageUrl} alt="" className="size-12 rounded-full" sizes="48px" />
              <div className="min-w-0">
                <p className="truncate font-semibold">{p.seller.name}</p>
                <p className="flex items-center gap-2 text-xs text-muted-foreground">
                  <Rating value={p.seller.rating} />
                  {p.seller.locality && <><MapPin className="size-3" />{p.seller.locality}</>}
                </p>
              </div>
            </Link>
            {shop?.phone && <Button asChild variant="outline" className="w-full"><a href={`tel:${shop.phone}`}>Call seller</a></Button>}
          </div>
        </div>

        <aside className="surface h-fit space-y-3 p-4 md:col-span-2 xl:col-span-1">
          <Price minor={p.priceMinor} mrpMinor={p.mrpMinor} large />
          {saved > 0 && <p className="rounded-lg bg-success-bg px-3 py-2 text-sm font-medium text-success">You save {rupees(saved)}</p>}
          {p.stockLeft != null && p.stockLeft > 0 && p.stockLeft <= 5 && <p className="text-sm font-medium text-warning">Only {p.stockLeft} left</p>}
          <QuantityControl line={line} disabled={!p.isAvailable} className="w-full" />
          <Button className="h-11 w-full" disabled={!p.isAvailable} onClick={buyNow}><Zap /> Buy now</Button>
          {cart.quantityOf(p.id) > 0 && (
            <Button asChild variant="secondary" className="h-11 w-full"><Link href="/cart/"><ShoppingCart /> Go to cart</Link></Button>
          )}
          <ul className="space-y-2 border-t pt-3 text-sm">
            {p.supportsPickup && <li className="flex gap-2"><Store className="size-4 text-muted-foreground" />Pickup from the shop</li>}
            {p.supportsDelivery && (
              <li className="flex gap-2"><Truck className="size-4 text-muted-foreground" />Delivery by the shop{p.deliveryFeeMinor ? ` • ${rupees(p.deliveryFeeMinor)}` : ' • Free'}</li>
            )}
            {p.returnPolicyLabel && <li className="text-muted-foreground">{p.returnPolicyLabel}</li>}
          </ul>
          <OpenInApp path={path} />
        </aside>
      </div>
    </div>
  );
}
