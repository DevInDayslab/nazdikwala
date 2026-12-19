'use client';

import { useRouter, useSearchParams } from 'next/navigation';
import { Ban, Bell, CalendarCheck, Heart, MapPin, Ticket, User, Wallet } from 'lucide-react';
import { Chip } from '../shop/bits';
import { Blocked, Profile, RowList, Wishlist } from './account-extras';
import { AddressBook } from './addresses';
import { LoginGate } from './login-gate';
import { WalletPanel } from './money';
import { Tickets } from './tickets';

const tabs = {
  profile: ['Profile', User], wallet: ['Wallet', Wallet], wishlist: ['Wishlist', Heart], addresses: ['Addresses', MapPin],
  bookings: ['Bookings', CalendarCheck], tickets: ['Tickets', Ticket], notifications: ['Notifications', Bell], blocked: ['Blocked users', Ban],
} as const;
type Tab = keyof typeof tabs;

function Account() {
  const router = useRouter();
  const wanted = useSearchParams().get('tab') as Tab | null;
  const tab: Tab = wanted && wanted in tabs ? wanted : 'profile';
  return (
    <div className="space-y-4">
      <h1 className="title-page">My account</h1>
      <div className="no-scrollbar flex gap-2 overflow-x-auto">
        {(Object.keys(tabs) as Tab[]).map((t) => {
          const [text, Icon] = tabs[t];
          return <Chip key={t} active={tab === t} onClick={() => router.replace(`/account/?tab=${t}`, { scroll: false })}><Icon aria-hidden className="size-4" />{text}</Chip>;
        })}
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
      {tab === 'blocked' && <Blocked />}
      {tab === 'notifications' && <RowList path="/notifications" empty="No notifications" />}
    </div>
  );
}

export default function AccountView() {
  return <LoginGate title="Log in to your account"><Account /></LoginGate>;
}
