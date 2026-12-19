'use client';

/* Posting and managing Buy / Sell ads. */
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { X } from 'lucide-react';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Checkbox } from '@/components/ui/checkbox';
import { Input } from '@/components/ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { label } from '@/lib/format';
import { useLocation } from '@/lib/location';
import type { Listing } from '@/lib/types';
import { uploadImage } from '@/lib/upload';
import { Empty, GridSkeleton, Photo } from '../shop/bits';
import { LoginGate } from './login-gate';

const categories = ['Mobiles', 'Electronics', 'Furniture', 'Vehicles', 'Books & Study', 'Fashion', 'Home & Kitchen', 'Other'];
const conditions = ['New', 'Like New', 'Good', 'Fair'];
type Status = { termsAccepted: boolean; liveCount: number; maxLive: number };

export function Terms({ onAccepted }: { onAccepted: () => void }) {
  const [agreed, setAgreed] = useState(false);
  const accept = () => api('/marketplace/terms/accept', { method: 'POST' }).then(onAccepted, (e) => toast.error(e.message));
  return (
    <div className="surface mx-auto max-w-md space-y-3 p-5 text-sm">
      <h2 className="title-section">Before you sell</h2>
      <ul className="ml-4 list-disc space-y-1">
        <li>Sell only your own, legal items, described honestly.</li>
        <li>No weapons, drugs, animals, counterfeit or adult items.</li>
        <li>Meet in a public place and check the item before paying.</li>
        <li>Gloxal does not hold payments between buyers and sellers.</li>
      </ul>
      <label className="flex gap-2"><Checkbox checked={agreed} onCheckedChange={(v) => setAgreed(v === true)} />I agree to the <a className="underline" href="/community-guidelines/">community guidelines</a></label>
      <Button className="w-full" disabled={!agreed} onClick={accept}>Continue</Button>
    </div>
  );
}

function Form() {
  const router = useRouter();
  const { place, setPickerOpen } = useLocation();
  const status = useSWR<Status>('/marketplace/me');
  const [images, setImages] = useState<{ assetId: string; url: string }[]>([]);
  const [category, setCategory] = useState('');
  const [condition, setCondition] = useState('');
  const [busy, setBusy] = useState(false);

  if (!status.data) return <GridSkeleton count={2} />;
  if (!status.data.termsAccepted) return <Terms onAccepted={() => status.mutate()} />;
  if (status.data.liveCount >= status.data.maxLive) {
    return <Empty art="buy-and-sell" title={`You already have ${status.data.maxLive} live ads`} action={<Button asChild><Link href="/buy-sell/mine/">Manage my ads</Link></Button>} />;
  }

  const addPhotos = async (files: FileList | null) => {
    if (!files) return;
    setBusy(true);
    try {
      for (const file of [...files].slice(0, 4 - images.length)) {
        const photo = await uploadImage(file, 'listing_image');
        setImages((all) => [...all, photo]);
      }
    } catch (e) {
      toast.error((e as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const submit = async (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const price = Number(form.get('price') || 0);
    setBusy(true);
    try {
      const ad = await api<Listing>('/listings', {
        method: 'POST',
        body: {
          title: form.get('title'),
          description: form.get('description'),
          category,
          condition,
          price,
          isFree: price === 0,
          images: images.map((i) => i.assetId),
          locality: form.get('locality'),
          latitude: place!.lat,
          longitude: place!.lng,
        },
      });
      toast.success('Your ad is live');
      router.replace(`/b/${ad.shortCode}/`);
    } catch (e) {
      toast.error((e as Error).message);
      setBusy(false);
    }
  };

  return (
    <form onSubmit={submit} className="surface mx-auto max-w-xl space-y-3 p-4 sm:p-5">
      <h1 className="title-page">Post an ad</h1>
      <div className="flex flex-wrap gap-2">
        {images.map(({ assetId, url: src }) => (
          <div key={assetId} className="relative">
            <Photo src={src} alt="" className="size-20 rounded-lg" sizes="80px" />
            <button type="button" aria-label="Remove photo" onClick={() => setImages((all) => all.filter((x) => x.assetId !== assetId))} className="absolute -right-1.5 -top-1.5 rounded-full border bg-white p-0.5"><X className="size-3" /></button>
          </div>
        ))}
        {images.length < 4 && (
          <label className="flex size-20 cursor-pointer items-center justify-center rounded-lg border border-dashed text-center text-xs text-muted-foreground">
            Add photo
            <input type="file" accept="image/*" multiple className="sr-only" onChange={(e) => addPhotos(e.target.files)} />
          </label>
        )}
      </div>
      <Input name="title" aria-label="Title" placeholder="Title" required minLength={3} maxLength={80} />
      <Textarea name="description" aria-label="Description" placeholder="Describe it (at least 10 characters)" required minLength={10} maxLength={1000} />
      <div className="grid grid-cols-2 gap-2">
        <Select value={category} onValueChange={setCategory}>
          <SelectTrigger aria-label="Category" className="w-full"><SelectValue placeholder="Category" /></SelectTrigger>
          <SelectContent>{categories.map((c) => <SelectItem key={c} value={c}>{c}</SelectItem>)}</SelectContent>
        </Select>
        <Select value={condition} onValueChange={setCondition}>
          <SelectTrigger aria-label="Condition" className="w-full"><SelectValue placeholder="Condition" /></SelectTrigger>
          <SelectContent>{conditions.map((c) => <SelectItem key={c} value={c}>{c}</SelectItem>)}</SelectContent>
        </Select>
      </div>
      <Input name="price" type="number" min={0} aria-label="Price in rupees" placeholder="Price in ₹ (leave empty if free)" />
      <Input name="locality" aria-label="Locality" placeholder="Locality" required minLength={2} maxLength={120} defaultValue={place?.label} />
      {!place && <Button type="button" variant="outline" onClick={() => setPickerOpen(true)}>Set your location</Button>}
      <Button type="submit" className="w-full" disabled={busy || !images.length || !category || !condition || !place}>{busy ? 'Please wait…' : 'Post ad'}</Button>
    </form>
  );
}

function Mine() {
  const { data, mutate } = useSWR<{ data: (Listing & { status: string })[] }>('/me/listings');
  if (!data) return <GridSkeleton count={2} />;
  const act = (id: string, method: 'PATCH' | 'DELETE', body?: object) =>
    api(`/listings/${id}`, { method, body }).then(() => mutate(), (e) => toast.error(e.message));
  return (
    <div className="mx-auto max-w-3xl space-y-3">
      <div className="flex items-center justify-between"><h1 className="title-page">My ads</h1><Button asChild><Link href="/buy-sell/new/">Post an ad</Link></Button></div>
      {!data.data.length && <Empty art="buy-and-sell" title="You have not posted any ads" />}
      {data.data.map((ad) => (
        <div key={ad.id} className="surface flex flex-wrap items-center gap-3 p-3">
          <Photo src={ad.images[0]} alt="" className="size-20 rounded-lg" sizes="80px" />
          <Link href={`/b/${ad.shortCode}/`} className="min-w-0 flex-1 basis-40 text-sm">
            <p className="truncate font-semibold">{ad.title}</p>
            <p>{ad.isFree ? 'Free' : `₹${ad.price.toLocaleString('en-IN')}`}</p>
            <p className="text-xs text-muted-foreground">{label(ad.status.toUpperCase())}</p>
          </Link>
          {ad.status.toUpperCase() === 'ACTIVE' || ad.status.toUpperCase() === 'LIVE' ? (
            <Button size="sm" variant="outline" onClick={() => act(ad.id, 'PATCH', { action: 'sold' })}>Mark sold</Button>
          ) : (
            <Button size="sm" variant="outline" onClick={() => act(ad.id, 'PATCH', { action: 'relist' })}>Relist</Button>
          )}
          <Button size="sm" variant="ghost" className="text-destructive" onClick={() => confirm('Delete this ad?') && act(ad.id, 'DELETE')}>Delete</Button>
        </div>
      ))}
    </div>
  );
}

export function PostAdView() {
  return <LoginGate title="Log in to sell something"><Form /></LoginGate>;
}
export function MyAdsView() {
  return <LoginGate title="Log in to see your ads"><Mine /></LoginGate>;
}
