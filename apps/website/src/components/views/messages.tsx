'use client';

import { MessageCircle, Search } from 'lucide-react';
import { useRouter, useSearchParams } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { cn } from '@/lib/utils';
import { Empty, GridSkeleton, Photo } from '../shop/bits';
import { type Conversation, Thread } from './chat-thread';
import { LoginGate } from './login-gate';

const FILTERS = [['all', 'All'], ['shops', 'Shops'], ['buySell', 'Buy & Sell']] as const;

function Chats() {
  const router = useRouter();
  const selected = useSearchParams().get('c');
  const [filter, setFilter] = useState<(typeof FILTERS)[number][0]>('all');
  const [query, setQuery] = useState('');
  const { data, mutate } = useSWR<{ data: Conversation[] }>('/conversations?include=p2p', { refreshInterval: 15_000 });
  const listed = data?.data.find((c) => c.id === selected);
  // A chat just opened from a shop page may not be in the list yet.
  const single = useSWR<Conversation>(data && selected && !listed ? `/conversations/${selected}` : null);
  const chat = listed ?? single.data;

  if (!data) return <GridSkeleton count={3} />;
  if (!data.data.length && !selected) return <Empty art="inbox" title="No conversations yet" text="Messages from sellers, order updates and support will appear here." />;

  const open = (id: string) => router.replace(id ? `/messages/?c=${id}` : '/messages/', { scroll: false });
  const unread = data.data.reduce((sum, c) => sum + (c.unreadCount ?? 0), 0);
  const words = query.trim().toLowerCase();
  const shown = data.data.filter(
    (c) => (filter === 'all' || (filter === 'buySell') === (c.kind === 'BUY_SELL')) && (!words || `${c.vendorName} ${c.lastMessagePreview}`.toLowerCase().includes(words)),
  );

  return (
    <div className="surface grid h-[calc(100dvh-17rem)] min-h-[30rem] grid-rows-[minmax(0,1fr)] overflow-hidden md:grid-cols-[320px_1fr]">
      <div className={cn('flex min-h-0 flex-col md:border-r', selected && 'hidden md:flex')}>
        <div className="space-y-3 border-b p-3">
          <div className="flex items-baseline justify-between">
            <h1 className="title-section">Messages</h1>
            {unread > 0 && <span className="text-xs font-semibold text-brand">{unread} unread</span>}
          </div>
          <label className="flex h-10 items-center gap-2 rounded-full bg-muted px-3 focus-within:ring-2 focus-within:ring-primary/30">
            <Search aria-hidden className="size-4 text-muted-foreground" />
            <input aria-label="Search chats" placeholder="Search chats, orders, sellers..." value={query} onChange={(e) => setQuery(e.target.value)} className="min-w-0 flex-1 bg-transparent text-sm outline-none" />
          </label>
          <div className="flex gap-2">
            {FILTERS.map(([value, text]) => (
              <button key={value} type="button" aria-pressed={filter === value} onClick={() => setFilter(value)} className={cn('rounded-full border px-3 py-1.5 text-xs font-medium', filter === value && 'border-primary bg-primary text-white')}>
                {text}
              </button>
            ))}
          </div>
        </div>
        <ul className="min-h-0 flex-1 space-y-2 overflow-y-auto p-2">
          {!shown.length && (
            <li className="flex flex-col items-center gap-1 px-4 py-10 text-center">
              <MessageCircle aria-hidden className="size-8 text-muted-foreground" />
              <p className="text-sm font-semibold">{words ? 'No chats match your search' : `No ${FILTERS.find(([v]) => v === filter)![1].toLowerCase()} chats`}</p>
              {words && <p className="text-xs text-muted-foreground">Try a different keyword or clear your search.</p>}
            </li>
          )}
          {shown.map((c) => {
            const fresh = (c.unreadCount ?? 0) > 0;
            return (
              <li key={c.id}>
                <button type="button" onClick={() => open(c.id)} className={cn('flex w-full items-center gap-3 rounded-xl border p-3 text-left hover:border-primary/40', fresh && 'border-primary/20 bg-secondary', selected === c.id && 'border-primary bg-secondary')}>
                  <Photo src={c.vendorImageUrl} alt="" className="size-12 shrink-0 rounded-full" sizes="48px" />
                  <span className="min-w-0 flex-1">
                    <span className="flex items-baseline justify-between gap-2">
                      <span className={cn('truncate text-sm', fresh ? 'font-bold' : 'font-semibold')}>{c.vendorName}</span>
                      <span className={cn('shrink-0 text-[11px]', fresh ? 'font-semibold text-brand' : 'text-muted-foreground')}>{c.timeLabel}</span>
                    </span>
                    <span className="flex items-center justify-between gap-2">
                      <span className={cn('truncate text-xs', fresh ? 'font-semibold' : 'text-muted-foreground')}>{c.lastMessagePreview || 'No messages yet'}</span>
                      {fresh && <span className="flex min-w-5 shrink-0 justify-center rounded-full bg-brand px-1.5 text-[11px] font-bold text-white">{c.unreadCount! > 99 ? '99+' : c.unreadCount}</span>}
                    </span>
                  </span>
                </button>
              </li>
            );
          })}
        </ul>
      </div>
      <section className={cn('flex min-h-0 flex-col', selected ? 'fixed inset-0 z-40 bg-card md:static md:z-auto' : 'hidden md:flex')}>
        {chat ? (
          <Thread key={chat.id} chat={chat} onBack={() => open('')} onChanged={() => mutate()} onGone={() => { open(''); mutate(); }} />
        ) : selected ? (
          <div className="p-3">{single.error ? <p className="text-sm text-muted-foreground">Conversation not found.</p> : <GridSkeleton count={2} />}</div>
        ) : (
          <p className="m-auto text-sm text-muted-foreground">Pick a chat</p>
        )}
      </section>
    </div>
  );
}

export default function MessagesView() {
  return <LoginGate title="Log in to chat with shops"><Chats /></LoginGate>;
}
