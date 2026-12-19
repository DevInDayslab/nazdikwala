'use client';

import { useRouter, useSearchParams } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import Link from 'next/link';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { label, shortDate } from '@/lib/format';
import type { Shop } from '@/lib/types';
import { Chip, Empty, GridSkeleton } from '../shop/bits';
import { ShopRow } from '../shop/cards';
import { AddressBook } from './addresses';
import { LoginGate } from './login-gate';
import { WalletPanel } from './money';
import { Tickets } from './tickets';

const tabs = { profile: 'Profile', wallet: 'Wallet', wishlist: 'Wishlist', addresses: 'Addresses', bookings: 'Bookings', tickets: 'Tickets', notifications: 'Notifications' } as const;
type Tab = keyof typeof tabs;
type Row = { id: string; status?: string; title?: string; body?: string; serviceName?: string; shopName?: string; vendorName?: string; bookingDate?: string; bookingTime?: string; createdAt?: string;  };
type Rows = { data?: Row[] } | Row[];
const rows = (d: Rows) => (Array.isArray(d) ? d : (d.data ?? []));

function Profile() {
  const { user, signOut } = useAuth();
  const [name, setName] = useState<string | null>(null);
  const save = () =>
    api('/me', { method: 'PATCH', body: { name: name!.trim() } }).then(() => { toast.success('Saved'); location.reload(); }, (e) => toast.error(e.message));
  if (!user) return <GridSkeleton count={1} />;
  return (
    <div className="surface max-w-md space-y-3 p-4 text-sm">
      <label className="block space-y-1 font-medium">Name<Input value={name ?? user.name ?? ''} onChange={(e) => setName(e.target.value)} /></label>
      <p className="text-muted-foreground">{[user.phone, user.email].filter(Boolean).join(' • ')}</p>
      <div className="flex gap-2">
        <Button disabled={!name?.trim()} onClick={save}>Save</Button>
        <Button asChild variant="outline"><Link href="/orders/">My orders</Link></Button>
        <Button asChild variant="outline"><Link href="/premium/">Premium</Link></Button>
        <Button variant="ghost" onClick={() => signOut()}>Log out</Button>
      </div>
    </div>
  );
}

function Wishlist() {
  const { data } = useSWR<{ data: Shop[] }>('/me/favorites');
  if (!data) return <GridSkeleton count={2} />;
  if (!data.data.length) return <Empty art="saved" title="Nothing saved yet" text="Tap the heart on a shop to keep it here." />;
  return <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">{data.data.map((s) => <ShopRow key={s.id} shop={s} />)}</div>;
}

function RowList({ path, empty }: { path: string; empty: string }) {
  const { data } = useSWR<Rows>(path);
  if (!data) return <GridSkeleton count={2} />;
  if (!rows(data).length) return <Empty art="inbox" title={empty} />;
  return (
    <ul className="space-y-3">
      {rows(data).map((r) => (
        <li key={r.id} className="surface p-4 text-sm">
          <p className="font-semibold">{r.serviceName ?? r.title ?? r.shopName ?? r.vendorName ?? 'Booking'}</p>
          {r.body && <p>{r.body}</p>}
          <p className="text-muted-foreground">
            {[r.title ? undefined : (r.shopName ?? r.vendorName), r.bookingDate && `${r.bookingDate} ${r.bookingTime}`, !r.bookingDate && r.createdAt && shortDate(r.createdAt), r.status && label(r.status)].filter(Boolean).join(' • ')}
          </p>
        </li>
      ))}
    </ul>
  );
}

function Account() {
  const router = useRouter();
  const wanted = useSearchParams().get('tab') as Tab | null;
  const tab: Tab = wanted && wanted in tabs ? wanted : 'profile';
  return (
    <div className="space-y-4">
      <h1 className="title-page">My account</h1>
      <div className="no-scrollbar flex gap-2 overflow-x-auto">
        {(Object.keys(tabs) as Tab[]).map((t) => <Chip key={t} active={tab === t} onClick={() => router.replace(`/account/?tab=${t}`, { scroll: false })}>{tabs[t]}</Chip>)}
      </div>
      {tab === 'profile' && <Profile />}
      {tab === 'wishlist' && <Wishlist />}
      {tab === 'addresses' && <AddressBook />}
      {tab === 'bookings' && (
        <div className="space-y-4">
          <RowList path="/service-bookings" empty="No service bookings" />
          <RowList path="/table-bookings" empty="No table bookings" />
        </div>
      )}
      {tab === 'wallet' && <WalletPanel />}
      {tab === 'tickets' && <Tickets />}
      {tab === 'notifications' && <RowList path="/notifications" empty="No notifications" />}
    </div>
  );
}

export default function AccountView() {
  return <LoginGate title="Log in to your account"><Account /></LoginGate>;
}
