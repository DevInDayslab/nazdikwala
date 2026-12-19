'use client';

/* The crown, the upgrade prompts and the locked price history. */
import Link from 'next/link';
import { ChartLine, Crown, Heart, Lock, MapPin } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogTitle } from '@/components/ui/dialog';
import { rupees, shortDate } from '@/lib/format';
import { FREE_SAVE_LIMIT, RADIUS_OPTIONS, setRadius, usePremium } from '@/lib/premium';
import { cn } from '@/lib/utils';

const gradient = 'bg-gradient-to-br from-primary to-[#4a2f86] text-white';

function Badge({ className }: { className?: string }) {
  return (
    <span className={cn('flex shrink-0 items-center justify-center rounded-full bg-[#ffe08a]/20', className)}>
      <Crown aria-hidden className="size-1/2 text-[#ffe08a]" />
    </span>
  );
}

/** Beside the header chat button. Gone once the account is Premium. */
export function CrownButton() {
  const { isPremium, ready } = usePremium();
  if (!ready || isPremium) return null;
  return (
    <Link href="/premium/" aria-label="Go Premium" title="Go Premium" className={cn('flex size-9 shrink-0 items-center justify-center rounded-full', gradient)}>
      <Crown aria-hidden className="size-4 text-[#ffe08a]" />
    </Link>
  );
}

/** Premium members choose the distance, above the list. */
export function RadiusBar() {
  const { isPremium, ready, radius } = usePremium();
  if (!ready || !isPremium) return null;
  return (
    <div role="group" aria-label="Search distance" className="no-scrollbar flex gap-2 overflow-x-auto">
      {RADIUS_OPTIONS.map((meters) => (
        <button key={meters} type="button" aria-pressed={radius === meters} onClick={() => setRadius(meters)} className={cn('shrink-0 rounded-full border bg-card px-3 py-1.5 text-xs font-medium', radius === meters && 'border-primary bg-primary text-white')}>
          {meters / 1000} km
        </button>
      ))}
    </div>
  );
}

/** Free: shown where the list ends, saying how far it reached and the way out. */
export function UpgradeCard() {
  const { isPremium, ready, radius } = usePremium();
  if (!ready || isPremium) return null;
  return (
    <Link href="/premium/" className={cn('flex items-center gap-3 rounded-2xl p-3', gradient)}>
      <Badge className="size-9" />
      <span className="min-w-0 flex-1">
        <span className="block text-sm font-semibold">See more with Premium</span>
        <span className="block text-xs text-white/70">Showing shops within {radius / 1000} km</span>
      </span>
      <span className="shrink-0 rounded-full bg-brand px-3 py-1.5 text-xs font-semibold">Upgrade</span>
    </Link>
  );
}

export function SearchPremiumCard() {
  return (
    <div className={cn('flex flex-wrap items-center gap-3 rounded-2xl p-4', gradient)}>
      <Badge className="size-11" />
      <div className="min-w-0 flex-1">
        <p className="font-semibold">Unlock Premium Benefits</p>
        <p className="text-sm text-white/70">See every shop in your area</p>
      </div>
      <Button asChild className="rounded-full bg-brand hover:bg-brand/90">
        <Link href="/premium/">View more</Link>
      </Button>
    </div>
  );
}

export function SaveLimitDialog({ open, onClose, kind = 'shops' }: { open: boolean; onClose: () => void; kind?: 'shops' | 'products' | 'events' }) {
  return (
    <Dialog open={open} onOpenChange={(next) => !next && onClose()}>
      <DialogContent className="gap-0 overflow-hidden p-0 sm:max-w-sm [&>button]:text-white">
        <div className={cn('flex flex-col items-center gap-3 px-6 py-7 text-center', gradient)}>
          <Badge className="size-14" />
          <DialogTitle>You’ve saved {FREE_SAVE_LIMIT} {kind}</DialogTitle>
          <DialogDescription className="text-white/70">That’s the free limit. Go Premium to save as many as you like.</DialogDescription>
        </div>
        <div className="space-y-3 p-6 text-sm">
          {([[Heart, 'Unlimited saved shops, products and events'], [MapPin, 'Shops up to 50 km away'], [ChartLine, 'Price history and seller comparison']] as const).map(([Icon, text]) => (
            <p key={text} className="flex items-center gap-3"><Icon aria-hidden className="size-4 text-brand" />{text}</p>
          ))}
          <Button asChild className="mt-3 h-12 w-full bg-brand hover:bg-brand/90">
            <Link href="/premium/" onClick={onClose}>Go Premium</Link>
          </Button>
          <Button variant="ghost" className="w-full" onClick={onClose}>Not now</Button>
        </div>
      </DialogContent>
    </Dialog>
  );
}

export type PriceHistoryData = {
  priceHistory?: { priceMinor: number; effectiveFrom: string }[];
  nearbySellers?: { productId: string; vendorName: string; priceMinor: number; distanceMeters: number }[];
};

export function PriceHistory({ priceHistory = [], nearbySellers = [] }: PriceHistoryData) {
  const { isPremium, ready } = usePremium();
  if (!ready) return null;
  if (!isPremium) {
    return (
      <Link href="/premium/" className="surface flex items-center gap-3 p-4">
        <span className="flex size-9 shrink-0 items-center justify-center rounded-full bg-warning-bg"><ChartLine aria-hidden className="size-4 text-brand" /></span>
        <span className="min-w-0 flex-1 text-sm font-medium">Premium members can compare seller prices over time</span>
        <Lock aria-hidden className="size-4 text-muted-foreground" />
      </Link>
    );
  }
  return (
    <section className="surface space-y-3 p-4 text-sm">
      <h2 className="title-card">Price history</h2>
      {priceHistory.length ? (
        <ul className="divide-y">
          {priceHistory.map((h) => (
            <li key={h.effectiveFrom} className="flex justify-between py-2"><span className="text-muted-foreground">{shortDate(h.effectiveFrom)}</span><b>{rupees(h.priceMinor)}</b></li>
          ))}
        </ul>
      ) : (
        <p className="text-muted-foreground">No price history yet for this product</p>
      )}
      {nearbySellers.length > 0 && (
        <>
          <h3 className="font-semibold">Nearby sellers</h3>
          <ul className="divide-y">
            {nearbySellers.map((s) => (
              <li key={s.productId}>
                <Link href={`/products/${s.productId}/`} className="flex justify-between gap-3 py-2"><span className="truncate">{s.vendorName}</span><b>{rupees(s.priceMinor)}</b></Link>
              </li>
            ))}
          </ul>
        </>
      )}
    </section>
  );
}
