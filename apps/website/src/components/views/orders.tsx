'use client';

import Link from 'next/link';
import { useState } from 'react';
import useSWR from 'swr';
import { label, rupees, shortDate } from '@/lib/format';
import type { OrderSummary } from '@/lib/types';
import { Chip, Empty, ErrorState, GridSkeleton } from '../shop/bits';
import { LoginGate } from './login-gate';

function List() {
  const [status, setStatus] = useState<'active' | 'past' | 'all'>('all');
  const { data, error, mutate } = useSWR<{ data: OrderSummary[] }>(`/orders?status=${status}`, { refreshInterval: 20_000 });
  return (
    <div className="mx-auto max-w-3xl space-y-4">
      <h1 className="title-page">My orders</h1>
      <div className="flex gap-2">
        {(['all', 'active', 'past'] as const).map((s) => <Chip key={s} active={status === s} onClick={() => setStatus(s)}>{label(s.toUpperCase())}</Chip>)}
      </div>
      {!data ? (
        error ? <ErrorState message={error.message} retry={() => mutate()} /> : <GridSkeleton count={3} />
      ) : !data.data.length ? (
        <Empty art="orders" title="No orders yet" />
      ) : (
        data.data.map((o) => (
          <Link key={o.id} href={`/orders/view/?id=${o.id}`} className="surface flex items-center justify-between gap-3 p-4 hover:shadow-md">
            <div>
              <p className="font-semibold">{o.vendorName}</p>
              <p className="text-xs text-muted-foreground">#{o.orderNumber} • {shortDate(o.createdAt)}</p>
              <p className="mt-1 text-xs font-medium text-brand">{label(o.orderStatus)}</p>
            </div>
            <span className="font-bold">{rupees(o.totalAmountMinor)}</span>
          </Link>
        ))
      )}
    </div>
  );
}

export default function OrdersView() {
  return <LoginGate title="Log in to see your orders"><List /></LoginGate>;
}
