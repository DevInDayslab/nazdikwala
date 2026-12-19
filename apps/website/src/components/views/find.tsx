'use client';

/* Find a shop by its code or QR, or find products from a photo. */
import { Camera, QrCode } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { useHandoff } from '@/lib/handoff';
import { useLocation } from '@/lib/location';
import { shopPath } from '@/lib/qr';
import { usePremium } from '@/lib/premium';
import type { Product, Shop } from '@/lib/types';
import { uploadImage } from '@/lib/upload';
import { cn } from '@/lib/utils';
import { CardGrid, Empty, GridSkeleton, NeedsLocation } from '../shop/bits';
import { ProductCard } from '../shop/cards';
import { ScannerDialog } from '../shop/scanner';

type Match = { product: Product; vendor?: Shop; shop?: Shop };

const TILES = [
  ['qr', QrCode, 'Scan shop QR', 'Open a shop from its code', 'bg-gradient-to-br from-primary to-[#3b2f86] text-white'],
  ['photo', Camera, 'Search by photo', 'Snap a product to find it', 'bg-gradient-to-br from-brand to-[#c2410c] text-white'],
] as const;

export default function FindView() {
  const router = useRouter();
  const { place } = useLocation();
  const { requireAuth } = useAuth();
  const { radius } = usePremium();
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [result, setResult] = useState<{ matches: Match[]; message?: string } | null>(null);

  const go = (value: string) => {
    const path = shopPath(value);
    if (path) router.push(path);
    else toast.error('That is not a Gloxal shop code.');
  };
  const identify = (file?: File) => {
    if (!file || !place) return;
    requireAuth(async () => {
      setBusy(true);
      try {
        const { assetId } = await uploadImage(file, 'visual_search');
        setResult(await api('/visual-search/identify', { method: 'POST', body: { imageAssetId: assetId, lat: place.lat, lng: place.lng, radiusMeters: radius } }));
      } catch (e) {
        toast.error((e as Error).message);
      } finally {
        setBusy(false);
      }
    });
  };

  useHandoff((photo) => {
    if (place) identify(photo);
    else toast.error('Set your location first, then choose the photo again.');
  });

  return (
    <div className="mx-auto max-w-3xl space-y-4">
      <div>
        <h1 className="title-page">Quick find</h1>
        <p className="text-sm text-muted-foreground">Open a shop or find a product without typing much.</p>
      </div>

      <div className="grid grid-cols-2 gap-3">
        {TILES.map(([mode, Icon, title, text, tone]) => (
          <ScannerDialog key={mode} mode={mode}>
            <button type="button" className={cn('flex min-h-36 flex-col items-start justify-between gap-4 rounded-2xl p-4 text-left shadow-sm transition-shadow hover:shadow-lg sm:p-5', tone)}>
              <span className="flex size-11 items-center justify-center rounded-full bg-white/20">
                <Icon aria-hidden className="size-6" />
              </span>
              <span>
                <span className="block font-semibold leading-tight sm:text-lg">{title}</span>
                <span className="mt-1 block text-xs text-white/80 sm:text-sm">{text}</span>
              </span>
            </button>
          </ScannerDialog>
        ))}
      </div>

      <section className="surface space-y-3 p-4 sm:p-5">
        <div>
          <h2 className="title-card">Have a shop ID?</h2>
          <p className="text-xs text-muted-foreground sm:text-sm">It’s printed under the shop’s QR code.</p>
        </div>
        <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); go(code); }}>
          <Input aria-label="Shop ID" placeholder="GX-SHARMA-543210" autoCapitalize="characters" className="h-11" value={code} onChange={(e) => setCode(e.target.value)} />
          <Button type="submit" className="h-11 px-5" disabled={!code.trim()}>Open</Button>
        </form>
      </section>

      {!place && <NeedsLocation />}
      {busy && (
        <div role="status" className="space-y-3">
          <p className="text-sm text-muted-foreground">Looking for that product nearby…</p>
          <GridSkeleton />
        </div>
      )}
      {!busy && result && (
        result.matches.length ? (
          <section className="space-y-3">
            <h2 className="title-section">Found nearby</h2>
            <CardGrid>{result.matches.map((m) => <ProductCard key={m.product.id} product={m.product} shop={(m.vendor ?? m.shop)!} />)}</CardGrid>
          </section>
        ) : (
          <Empty title="No match nearby" text={result.message ?? 'Try a clearer photo of the product.'} />
        )
      )}
    </div>
  );
}
