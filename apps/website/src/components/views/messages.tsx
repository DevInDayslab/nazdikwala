'use client';

import { ArrowLeft, Send } from 'lucide-react';
import { useRouter, useSearchParams } from 'next/navigation';
import { useEffect, useRef, useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { api } from '@/lib/api';
import { cn } from '@/lib/utils';
import { Empty, GridSkeleton, Photo } from '../shop/bits';
import { LoginGate } from './login-gate';

type Conversation = { id: string; vendorName: string; vendorImageUrl: string | null; lastMessagePreview: string; timeLabel: string; unreadCount: number };
type Message = { id: string; body: string | null; senderRole: string; createdAt: string };

function Thread({ id, title, onBack }: { id: string; title: string; onBack: () => void }) {
  const { data, mutate } = useSWR<{ data: Message[] }>(`/conversations/${id}/messages`, { refreshInterval: 5000, dedupingInterval: 0 });
  const [text, setText] = useState('');
  const end = useRef<HTMLDivElement>(null);
  const count = data?.data.length;
  useEffect(() => {
    end.current?.scrollIntoView({ block: 'nearest' });
    if (count) api(`/conversations/${id}/read`, { method: 'POST' }).catch(() => {});
  }, [id, count]);
  const send = async (event: React.FormEvent) => {
    event.preventDefault();
    const body = text.trim();
    if (!body) return;
    setText('');
    try {
      await api(`/conversations/${id}/messages`, { method: 'POST', body: { body } });
      await mutate();
    } catch (e) {
      setText(body);
      toast.error((e as Error).message);
    }
  };
  return (
    <>
      <header className="flex items-center gap-2 border-b p-3">
        <Button variant="ghost" size="icon" className="md:hidden" aria-label="Back to chats" onClick={onBack}><ArrowLeft /></Button>
        <h2 className="truncate font-semibold">{title}</h2>
      </header>
      <div className="flex-1 space-y-2 overflow-y-auto p-3">
        {!data && <GridSkeleton count={2} />}
        {data?.data.map((m) => (
          <p key={m.id} className={cn('w-fit max-w-[80%] whitespace-pre-wrap break-words rounded-2xl px-3 py-2 text-sm', m.senderRole === 'CUSTOMER' ? 'ml-auto bg-primary text-white' : 'bg-muted', m.senderRole === 'SYSTEM' && 'mx-auto text-xs text-muted-foreground')}>
            {m.body ?? 'Photo (open in the app)'}
          </p>
        ))}
        <div ref={end} />
      </div>
      <form onSubmit={send} className="flex gap-2 border-t p-3">
        <Input aria-label="Message" placeholder="Write a message" maxLength={4000} value={text} onChange={(e) => setText(e.target.value)} />
        <Button type="submit" size="icon" aria-label="Send" disabled={!text.trim()}><Send /></Button>
      </form>
    </>
  );
}

function Chats() {
  const router = useRouter();
  const selected = useSearchParams().get('c');
  const { data } = useSWR<{ data: Conversation[] }>('/conversations?include=p2p', { refreshInterval: 15_000 });
  if (!data) return <GridSkeleton count={3} />;
  if (!data.data.length && !selected) return <Empty art="inbox" title="No messages yet" text="Chats with shops show up here." />;
  const open = (id: string) => router.replace(id ? `/messages/?c=${id}` : '/messages/', { scroll: false });
  return (
    <div className="surface grid h-[calc(100dvh-16rem)] min-h-96 overflow-hidden md:grid-cols-[300px_1fr]">
      <ul className={cn('overflow-y-auto md:border-r', selected && 'hidden md:block')}>
        {data.data.map((c) => (
          <li key={c.id}>
            <button type="button" onClick={() => open(c.id)} className={cn('flex w-full items-center gap-3 border-b p-3 text-left', selected === c.id && 'bg-secondary')}>
              <Photo src={c.vendorImageUrl} alt="" className="size-10 shrink-0 rounded-full" sizes="40px" />
              <span className="min-w-0 flex-1">
                <span className="block truncate text-sm font-semibold">{c.vendorName}</span>
                <span className="block truncate text-xs text-muted-foreground">{c.lastMessagePreview}</span>
              </span>
              {c.unreadCount > 0 && <span className="rounded-full bg-brand px-1.5 text-[11px] font-bold text-white">{c.unreadCount}</span>}
            </button>
          </li>
        ))}
      </ul>
      <section className={cn('flex min-h-0 flex-col', !selected && 'hidden md:flex')}>
        {selected ? (
          <Thread key={selected} id={selected} title={data.data.find((c) => c.id === selected)?.vendorName ?? 'Shop'} onBack={() => open('')} />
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
