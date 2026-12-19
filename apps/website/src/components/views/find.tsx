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
import { useLocation } from '@/lib/location';
import { RADIUS_METERS } from '@/lib/near';
import type { Product, Shop } from '@/lib/types';
import { uploadImage } from '@/lib/upload';
import { CardGrid, NeedsLocation } from '../shop/bits';
import { ProductCard } from '../shop/cards';

type Detector = { detect: (image: ImageBitmap) => Promise<{ rawValue: string }[]> };
type Match = { product: Product; vendor?: Shop; shop?: Shop };

/** The shop code inside a QR: a gloxal.com link or the code itself. */
function shopPath(value: string): string | null {
  const text = value.trim();
  const code = text.match(/(?:^|\/)((?:GX|NW)-[A-Za-z0-9-]+)\/?$/i)?.[1];
  if (code) return `/${code.toUpperCase()}/`;
  const id = text.match(/\/shops\/([A-Za-z0-9-]+)\/?$/)?.[1];
  return id ? `/shops/${id}/` : null;
}

export default function FindView() {
  const router = useRouter();
  const { place } = useLocation();
  const { requireAuth } = useAuth();
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [result, setResult] = useState<{ matches: Match[]; message?: string } | null>(null);

  const go = (value: string) => {
    const path = shopPath(value);
    if (path) router.push(path);
    else toast.error('That is not a Gloxal shop code.');
  };
  const scan = async (file?: File) => {
    if (!file) return;
    const Ctor = (window as unknown as { BarcodeDetector?: new (o: object) => Detector }).BarcodeDetector;
    if (!Ctor) return toast.error('This browser can’t read QR photos. Use your phone’s camera, or type the shop ID.');
    const [found] = await new Ctor({ formats: ['qr_code'] }).detect(await createImageBitmap(file));
    if (found) go(found.rawValue);
    else toast.error('No QR code found in that photo.');
  };
  const identify = (file?: File) => {
    if (!file || !place) return;
    requireAuth(async () => {
      setBusy(true);
      try {
        const { assetId } = await uploadImage(file, 'visual_search');
        setResult(await api('/visual-search/identify', { method: 'POST', body: { imageAssetId: assetId, lat: place.lat, lng: place.lng, radiusMeters: RADIUS_METERS } }));
      } catch (e) {
        toast.error((e as Error).message);
      } finally {
        setBusy(false);
      }
    });
  };

  return (
    <div className="mx-auto max-w-3xl space-y-4">
      <h1 className="title-page">Quick find</h1>
      <section className="surface space-y-3 p-4">
        <h2 className="flex items-center gap-2 title-card"><QrCode className="size-5" /> Shop ID or QR</h2>
        <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); go(code); }}>
          <Input aria-label="Shop ID" placeholder="e.g. GX-SHARMA-543210" value={code} onChange={(e) => setCode(e.target.value)} />
          <Button type="submit" disabled={!code.trim()}>Open</Button>
        </form>
        <label className="inline-block cursor-pointer text-sm underline">Scan a QR photo
          <input type="file" accept="image/*" capture="environment" className="sr-only" onChange={(e) => scan(e.target.files?.[0])} />
        </label>
      </section>
      {!place ? <NeedsLocation /> : (
        <section className="surface space-y-3 p-4">
          <h2 className="flex items-center gap-2 title-card"><Camera className="size-5" /> Search with a photo</h2>
          <label className="inline-flex h-10 cursor-pointer items-center rounded-md border px-4 text-sm font-medium">
            {busy ? 'Looking…' : 'Choose a photo'}
            <input type="file" accept="image/*" className="sr-only" disabled={busy} onChange={(e) => identify(e.target.files?.[0])} />
          </label>
          {result && (
            result.matches.length ? (
              <CardGrid>{result.matches.map((m) => <ProductCard key={m.product.id} product={m.product} shop={(m.vendor ?? m.shop)!} />)}</CardGrid>
            ) : (
              <p className="text-sm text-muted-foreground">{result.message ?? 'No matching products nearby.'}</p>
            )
          )}
        </section>
      )}
    </div>
  );
}
