'use client';

/* The rest of the app's profile: saved items, bookings, inbox, blocked people, photo and help. */
import Link from 'next/link';
import { Camera, ChevronRight, CircleHelp, CircleUser, ClipboardList, Crown, FileText, LogOut, ShieldCheck, Smartphone, Store, Tag, Trash2 } from 'lucide-react';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { label, rupees, shortDate } from '@/lib/format';
import { uploadImage } from '@/lib/upload';
import { cn } from '@/lib/utils';
import { toggleSaved, useWishlist } from '@/lib/wishlist';
import { Empty, ErrorState, GridSkeleton, Photo } from '../shop/bits';
import { FavoriteButton } from '../shop/cards';

export function Profile() {
  const { user, signOut } = useAuth();
  const me = useSWR<{ profileImageUrl?: string | null; gender?: string | null; dateOfBirth?: string | null }>('/me');
  const [form, setForm] = useState<Record<string, string>>({});
  const [busy, setBusy] = useState(false);
  if (!user) return <GridSkeleton count={1} />;
  const value = { name: user.name ?? '', email: user.email ?? '', gender: me.data?.gender ?? '', dateOfBirth: me.data?.dateOfBirth?.slice(0, 10) ?? '', ...form };
  const set = (key: string) => (e: { target: { value: string } }) => setForm((f) => ({ ...f, [key]: e.target.value }));
  const patch = async (body: Record<string, string>) => {
    await api('/me', { method: 'PATCH', body });
    toast.success('Saved');
  };
  const run = (work: () => Promise<unknown>) => {
    setBusy(true);
    work().catch((e) => toast.error((e as Error).message)).finally(() => setBusy(false));
  };
  const save = (e: React.FormEvent) => {
    e.preventDefault();
    run(async () => {
      await patch(Object.fromEntries(Object.entries(value).filter(([, v]) => v.trim()).map(([k, v]) => [k, v.trim()])));
      location.reload();
    });
  };
  const photo = (file?: File) => file && run(async () => {
    const { url } = await uploadImage(file, 'profile_image');
    await patch({ profileImageUrl: url });
    await me.mutate();
  });
  return (
    <div className="grid max-w-3xl gap-4 md:grid-cols-[1fr_16rem]">
      <form onSubmit={save} className="surface space-y-3 p-4 text-sm">
        <label className="relative mx-auto block size-20 cursor-pointer">
          {me.data?.profileImageUrl ? <Photo src={me.data.profileImageUrl} alt="Your photo" className="size-20 rounded-full" sizes="80px" /> : <CircleUser aria-hidden className="size-20 text-muted-foreground" />}
          <span className="absolute bottom-0 right-0 flex size-7 items-center justify-center rounded-full bg-primary text-white"><Camera className="size-3.5" /></span>
          <input type="file" accept="image/*" aria-label="Change photo" className="sr-only" disabled={busy} onChange={(e) => photo(e.target.files?.[0])} />
        </label>
        <label className="block space-y-1 font-medium">Name<Input required value={value.name} onChange={set('name')} /></label>
        <label className="block space-y-1 font-medium">Email<Input type="email" value={value.email} onChange={set('email')} /></label>
        <label className="block space-y-1 font-medium">Gender
          <select value={value.gender} onChange={set('gender')} className="block h-9 w-full rounded-md border bg-card px-3 font-normal">
            <option value="">Not set</option>
            {['Male', 'Female', 'Other'].map((g) => <option key={g}>{g}</option>)}
          </select>
        </label>
        <label className="block space-y-1 font-medium">Date of birth<Input type="date" value={value.dateOfBirth} onChange={set('dateOfBirth')} /></label>
        {user.phone && <p className="text-muted-foreground">{user.phone}</p>}
        <Button type="submit" disabled={busy || !value.name.trim()} className="w-full">Save</Button>
      </form>
      <nav aria-label="More" className="surface h-fit divide-y text-sm font-medium">
        {([['My orders', '/orders/', ClipboardList], ['My ads', '/buy-sell/mine/', Tag], ['Premium', '/premium/', Crown], ['Help Center', '/help/', CircleHelp], ['Terms & Conditions', '/terms-and-conditions/', FileText], ['Privacy Policy', '/privacy-policy/', ShieldCheck], ['Sell on Gloxal', '/sell-on-gloxal/', Store], ['About the app', '/get-started/', Smartphone]] as const).map(([text, href, Icon]) => (
          <Link key={href} href={href} className="flex items-center gap-3 px-4 py-3 hover:bg-muted"><Icon aria-hidden className="size-4 shrink-0 text-brand" /><span className="flex-1">{text}</span><ChevronRight aria-hidden className="size-4 text-muted-foreground" /></Link>
        ))}
        <button type="button" onClick={() => signOut()} className="flex w-full items-center gap-3 px-4 py-3 text-left text-destructive hover:bg-muted"><LogOut aria-hidden className="size-4" />Log out</button>
        <DeleteAccount />
      </nav>
    </div>
  );
}

function DeleteAccount() {
  const { signOut } = useAuth();
  const [open, setOpen] = useState(false);
  const [busy, setBusy] = useState(false);
  const remove = async () => {
    setBusy(true);
    try {
      await api('/me', { method: 'DELETE' });
      await signOut();
      location.assign('/');
    } catch (e) {
      toast.error((e as Error).message);
      setBusy(false);
    }
  };
  return (
    <Dialog open={open} onOpenChange={(v) => !busy && setOpen(v)}>
      <DialogTrigger className="flex w-full items-center gap-3 px-4 py-3 text-left text-destructive hover:bg-muted"><Trash2 aria-hidden className="size-4" />Delete account</DialogTrigger>
      <DialogContent className="max-w-sm">
        <DialogHeader>
          <DialogTitle>Delete account?</DialogTitle>
          <DialogDescription>This permanently deletes your profile, saved addresses, wishlist and order history. You can&apos;t undo this.</DialogDescription>
        </DialogHeader>
        <Button variant="destructive" className="h-11" disabled={busy} onClick={remove}>{busy ? 'Deleting…' : 'Delete account'}</Button>
        <Button variant="outline" className="h-11" disabled={busy} onClick={() => setOpen(false)}>Keep account</Button>
      </DialogContent>
    </Dialog>
  );
}

export function Wishlist() {
  const { data } = useSWR<{ data: { vendorId: string; name: string; locality: string | null; imageUrl: string | null }[] }>('/me/favorites');
  const items = useWishlist();
  if (!data) return <GridSkeleton count={2} />;
  if (!data.data.length && !items.length) return <Empty art="saved" title="Nothing saved yet" text="Tap the heart on a shop, product or event to keep it here." />;
  return (
    <div className="space-y-5">
      {data.data.length > 0 && (
        <section className="space-y-3">
          <h2 className="title-section">Shops</h2>
          <ul className="grid grid-cols-1 gap-3 lg:grid-cols-2">
            {data.data.map((s) => (
              <li key={s.vendorId} className="surface flex items-center gap-3 p-3 text-sm">
                <Photo src={s.imageUrl} alt="" className="size-16 shrink-0 rounded-lg" sizes="64px" />
                <Link href={`/shops/${s.vendorId}/`} className="min-w-0 flex-1">
                  <span className="line-clamp-2 font-semibold">{s.name}</span>
                  <span className="text-muted-foreground">{s.locality}</span>
                </Link>
                <FavoriteButton shopId={s.vendorId} className="shrink-0 border" />
              </li>
            ))}
          </ul>
        </section>
      )}
      {(['product', 'event'] as const).map((kind) => {
        const list = items.filter((x) => (x.kind ?? 'product') === kind);
        return list.length > 0 && (
          <section key={kind} className="space-y-3">
            <h2 className="title-section">{kind === 'product' ? 'Products' : 'Events'}</h2>
            <ul className="grid grid-cols-1 gap-3 lg:grid-cols-2">
              {list.map((x) => (
                <li key={x.id} className="surface flex items-center gap-3 p-3 text-sm">
                  <Photo src={x.imageUrl} alt="" className="size-16 shrink-0 rounded-lg" sizes="64px" />
                  <Link href={kind === 'product' ? `/products/${x.id}/` : '/events/'} className="min-w-0 flex-1">
                    <span className="line-clamp-2 font-semibold">{x.name}</span>
                    <span className="text-muted-foreground">{x.priceMinor ? rupees(x.priceMinor) : 'Free entry'}</span>
                  </Link>
                  <Button variant="ghost" size="sm" onClick={() => toggleSaved(x)}>Remove</Button>
                </li>
              ))}
            </ul>
          </section>
        );
      })}
    </div>
  );
}

type Row = { id: string; status?: string; title?: string; body?: string; serviceName?: string; shopName?: string; vendorName?: string; bookingDate?: string; bookingTime?: string; createdAt?: string; readAt?: string | null; isRead?: boolean };
type Rows = { data?: Row[] } | Row[];

/** Bookings can be cancelled while pending; unread notifications are marked as they are opened. */
export function RowList({ path, empty }: { path: '/service-bookings' | '/table-bookings' | '/notifications'; empty: string }) {
  const { data, error, mutate } = useSWR<Rows>(path);
  if (!data) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton count={2} />;
  const list = Array.isArray(data) ? data : (data.data ?? []);
  if (!list.length) return <Empty art="inbox" title={empty} />;
  const inbox = path === '/notifications';
  const act = (work: Promise<unknown>) => work.then(() => mutate(), (e) => toast.error(e.message));
  return (
    <ul className="space-y-3">
      {list.map((r) => {
        const unread = inbox && !r.readAt && !r.isRead;
        return (
          <li key={r.id} className={cn('surface flex flex-wrap items-center gap-3 p-4 text-sm', unread && 'border-brand/40 bg-warning-bg')}>
            <div className="min-w-0 flex-1">
              <p className="break-words font-semibold">{r.serviceName ?? r.title ?? r.shopName ?? r.vendorName ?? 'Booking'}</p>
              {r.body && <p className="break-words">{r.body}</p>}
              <p className="text-muted-foreground">
                {[r.title ? undefined : (r.shopName ?? r.vendorName), r.bookingDate && `${r.bookingDate} ${r.bookingTime}`, !r.bookingDate && r.createdAt && shortDate(r.createdAt), r.status && label(r.status)].filter(Boolean).join(' • ')}
              </p>
            </div>
            {unread && <Button variant="outline" size="sm" onClick={() => act(api(`/notifications/${r.id}/read`, { method: 'POST' }))}>Mark read</Button>}
            {!inbox && ['REQUESTED', 'CONFIRMED', 'SCHEDULED'].includes(r.status ?? '') && (
              <Button variant="outline" size="sm" className="text-destructive" onClick={() => confirm('Cancel this booking?') && act(api(`${path}/${r.id}/status`, { method: 'PATCH', body: { status: 'CANCELLED' } }))}>Cancel</Button>
            )}
          </li>
        );
      })}
    </ul>
  );
}

export function Blocked() {
  const { data, error, mutate } = useSWR<{ data: { userId: string; name: string; imageUrl: string | null }[] }>('/me/blocked-users');
  if (!data) return error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton count={2} />;
  if (!data.data.length) return <Empty art="inbox" title="No blocked users" text="People you block in chat show up here." />;
  return (
    <ul className="max-w-xl space-y-3">
      {data.data.map((u) => (
        <li key={u.userId} className="surface flex items-center gap-3 p-3 text-sm">
          <Photo src={u.imageUrl} alt="" className="size-11 shrink-0 rounded-full" sizes="44px" />
          <span className="min-w-0 flex-1 truncate font-semibold">{u.name}</span>
          <Button variant="outline" size="sm" onClick={() => api(`/users/${u.userId}/block`, { method: 'DELETE' }).then(() => mutate(), (e) => toast.error(e.message))}>Unblock</Button>
        </li>
      ))}
    </ul>
  );
}
