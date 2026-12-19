'use client';

import { useState } from 'react';
import Link from 'next/link';
import { Heart, MapPin } from 'lucide-react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import type { Product, Shop } from '@/lib/types';
import { cn } from '@/lib/utils';
import { SaveLimitDialog } from './premium';
import { FREE_SAVE_LIMIT, usePremium } from '@/lib/premium';
import { Photo, Price, QuantityControl, Rating, Verified } from './bits';

export function FavoriteButton({ shopId, className }: { shopId: string; className?: string }) {
  const { signedIn, requireAuth } = useAuth();
  const { data, mutate } = useSWR<{ data: { vendorId: string }[] }>(signedIn ? '/me/favorites' : null);
  const saved = Boolean(data?.data.some((s) => s.vendorId === shopId));
  const { isPremium } = usePremium();
  const [full, setFull] = useState(false);
  const toggle = () =>
    requireAuth(async () => {
      if (!saved && !isPremium && (data?.data.length ?? 0) >= FREE_SAVE_LIMIT) return setFull(true);
      try {
        await api(`/me/favorites/${shopId}`, { method: saved ? 'DELETE' : 'POST' });
        await mutate();
      } catch (e) {
        toast.error((e as Error).message);
      }
    });
  return (
    <>
    <button
      type="button"
      onClick={toggle}
      aria-pressed={saved}
      aria-label={saved ? 'Remove from wishlist' : 'Save to wishlist'}
      className={cn('flex size-9 items-center justify-center rounded-full bg-white/95 shadow-sm', className)}
    >
      <Heart className={cn('size-4', saved && 'fill-destructive text-destructive')} />
    </button>
      <SaveLimitDialog open={full} onClose={() => setFull(false)} />
    </>
  );
}

function openLabel(shop: Shop) {
  if (shop.isOpen) return shop.openTill ? `Open till ${shop.openTill}` : 'Open';
  return shop.opensAt ? `Opens ${shop.opensAt}` : 'Closed';
}

export function ShopCard({ shop, className }: { shop: Shop; className?: string }) {
  return (
    <div className={cn('surface relative overflow-hidden transition-shadow hover:shadow-md', className)}>
      <Link href={`/shops/${shop.id}/`} className="block">
        <Photo src={shop.coverImageUrl ?? shop.imageUrl} alt="" className="aspect-[4/3]" />
        <div className="space-y-1 p-3">
          <h3 className="title-card truncate">{shop.name}</h3>
          <p className="truncate text-xs text-muted-foreground">
            {[shop.category, shop.locality].filter(Boolean).join(' • ') || 'Local shop'}
          </p>
          <div className="flex items-center justify-between gap-2">
            <Rating value={shop.rating} count={shop.reviewCount} />
            <span className="inline-flex items-center gap-0.5 text-xs text-muted-foreground">
              <MapPin aria-hidden className="size-3" />
              {shop.distance}
            </span>
          </div>
          <p className={cn('truncate text-xs font-medium', shop.isOpen ? 'text-success' : 'text-destructive')}>
            {openLabel(shop)}
          </p>
          {shop.offer && <p className="truncate text-xs font-semibold text-brand">{shop.offer}</p>}
        </div>
      </Link>
      {shop.isSponsored && (
        <span className="absolute left-2 top-2 rounded-md bg-primary px-1.5 py-0.5 text-[11px] text-white">Sponsored</span>
      )}
      <FavoriteButton shopId={shop.id} className="absolute right-2 top-2" />
    </div>
  );
}

/** Wide row used in "all shops near you" lists. */
export function ShopRow({ shop }: { shop: Shop }) {
  return (
    <div className="surface flex items-center gap-3 p-3 transition-shadow hover:shadow-md">
      <Link href={`/shops/${shop.id}/`} className="flex min-w-0 flex-1 items-center gap-3 sm:gap-4">
        <Photo src={shop.coverImageUrl ?? shop.imageUrl} alt="" className="size-20 shrink-0 rounded-lg sm:h-24 sm:w-28 xl:w-40" sizes="160px" />
        <div className="min-w-0 flex-1 space-y-1">
          <div className="flex flex-wrap items-center gap-2">
            <h3 className="title-card truncate">{shop.name}</h3>
            {shop.isVerified && <Verified />}
          </div>
          <p className="truncate text-xs text-muted-foreground">
            {[shop.category, shop.locality, shop.distance].filter(Boolean).join(' • ')}
          </p>
          <div className="flex flex-wrap items-center gap-x-3">
            <Rating value={shop.rating} count={shop.reviewCount} />
            <span className={cn('text-xs font-medium', shop.isOpen ? 'text-success' : 'text-destructive')}>
              {openLabel(shop)}
            </span>
          </div>
        </div>
        {shop.offer && (
          <span className="hidden rounded-lg bg-warning-bg px-3 py-2 text-xs font-semibold text-warning xl:block">
            {shop.offer}
          </span>
        )}
      </Link>
      <FavoriteButton shopId={shop.id} className="shrink-0 border" />
    </div>
  );
}

export function ProductCard({ product, shop, className }: { product: Product; shop: { id: string; name: string; distance?: string }; className?: string }) {
  return (
    <div className={cn('surface flex flex-col overflow-hidden transition-shadow hover:shadow-md', className)}>
      <Link href={`/products/${product.id}/`} className="flex-1">
        <Photo src={product.imageUrl} alt={product.name} className="aspect-square" />
        <div className="space-y-1 p-3 pb-2">
          <h3 className="line-clamp-2 min-h-10 text-sm font-medium leading-5">{product.name}</h3>
          <p className="truncate text-xs text-muted-foreground">
            {[shop.name, shop.distance].filter(Boolean).join(' • ')}
          </p>
          <Price minor={product.priceMinor} mrpMinor={product.mrpMinor} />
        </div>
      </Link>
      <div className="p-3 pt-0">
        <QuantityControl
          className="w-full"
          disabled={product.isAvailable === false}
          line={{
            productId: product.id,
            name: product.name,
            imageUrl: product.imageUrl,
            priceMinor: product.priceMinor,
            mrpMinor: product.mrpMinor,
            vendorId: shop.id,
            vendorName: shop.name,
          }}
        />
      </div>
    </div>
  );
}
