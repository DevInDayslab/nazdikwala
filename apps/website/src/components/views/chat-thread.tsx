'use client';

/* One conversation, matching the app's chat screen. */
import Link from 'next/link';
import { ArrowLeft, Ban, Bell, Check, CheckCheck, Clock, Flag, Info, MapPin, MessageCircle, Package, Phone, Receipt, Send, ShoppingBag, Tag } from 'lucide-react';
import { useEffect, useRef, useState } from 'react';
import { toast } from 'sonner';
import useSWR from 'swr';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogTitle } from '@/components/ui/dialog';
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuTrigger } from '@/components/ui/dropdown-menu';
import { api, tokens } from '@/lib/api';
import { API_URL, mediaUrl } from '@/lib/format';
import { cn } from '@/lib/utils';
import { GridSkeleton, Photo } from '../shop/bits';

type Listing = { id: string; title: string; price: number; isFree: boolean; imageUrl: string | null; status: string; isMine: boolean };
export type Conversation = {
  id: string;
  vendorId: string | null;
  vendorName: string;
  vendorImageUrl: string | null;
  vendorPhone?: string | null;
  kind?: 'SELLER' | 'ORDER' | 'SUPPORT' | 'BUY_SELL';
  orderId?: string | null;
  lastMessagePreview?: string;
  timeLabel?: string;
  unreadCount?: number;
  peerIsOnline?: boolean;
  shopIsOpen?: boolean;
  peerUserId?: string | null;
  peerDetails?: string | null;
  listing?: Listing | null;
  canSend?: boolean;
  blockedByMe?: boolean;
};
type Message = { id: string; body: string | null; senderRole: string; createdAt: string; isRead?: boolean; mediaUrl?: string | null; listing?: Listing | null };

const time = (iso: string) => new Date(iso).toLocaleTimeString('en-IN', { hour: 'numeric', minute: '2-digit' });
const day = (iso: string) => {
  const date = new Date(iso);
  const days = Math.round((new Date().setHours(0, 0, 0, 0) - new Date(iso).setHours(0, 0, 0, 0)) / 86_400_000);
  return days === 0 ? 'Today' : days === 1 ? 'Yesterday' : date.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' });
};

function quickReplies(c: Conversation) {
  if (c.kind === 'SUPPORT') return [[ShoppingBag, 'I need help with my order'], [Receipt, 'How do refunds work?']] as const;
  if (c.kind === 'BUY_SELL') return c.listing && !c.listing.isMine ? ([[Package, 'Is this available?'], [Tag, 'Best price?'], [MapPin, 'Where can we meet?']] as const) : [];
  if (c.kind === 'ORDER') return [];
  return [[Package, 'Is this item available?'], [Clock, 'What are your store timings?'], [Tag, 'Can I get a better price?']] as const;
}

function ListingLine({ listing }: { listing: Listing }) {
  return (
    <Link href="/buy-sell/" className="flex items-center gap-3 bg-card p-3 text-left">
      <Photo src={listing.imageUrl} alt="" className="size-12 shrink-0 rounded-lg" sizes="48px" />
      <span className="min-w-0 flex-1">
        <span className="block truncate text-sm font-semibold">{listing.title}</span>
        <span className="block text-sm font-bold text-primary">{listing.isFree ? 'Free' : `₹${listing.price.toLocaleString('en-IN')}`}</span>
      </span>
      {listing.status !== 'active' && listing.status !== 'ACTIVE' && (
        <span className="rounded-full bg-warning-bg px-2 py-0.5 text-[11px] font-semibold capitalize">{listing.status.toLowerCase()}</span>
      )}
    </Link>
  );
}

/** Chat photos need the signed-in token, so they are fetched and shown from memory. */
function Attachment({ source }: { source: string }) {
  const [url, setUrl] = useState<string | null>(null);
  useEffect(() => {
    let made = '';
    const full = source.startsWith('/') ? `${API_URL}${source}` : source;
    const own = full.startsWith(`${API_URL}/`);
    fetch(full, { headers: own ? { Authorization: `Bearer ${tokens.get()?.accessToken}` } : {} })
      .then((r) => (r.ok ? r.blob() : Promise.reject()))
      .then((blob) => setUrl((made = URL.createObjectURL(blob))))
      .catch(() => setUrl(mediaUrl(source)));
    return () => {
      if (made) URL.revokeObjectURL(made);
    };
  }, [source]);
  return url ? <img src={url} alt="Photo" className="max-h-64 w-56 rounded-xl object-cover" /> : <span className="block size-40 animate-pulse rounded-xl bg-black/10" />;
}

const SHOP_REASONS = [['harassment', 'Harassment or abuse'], ['fraud', 'Fraud or scam'], ['other', 'Inappropriate content']] as const;
const PERSON_REASONS = [['fraud', 'Scam or fraud'], ['fake_listing', 'Fake or prohibited item'], ['harassment', 'Abuse or harassment'], ['other', 'Something else']] as const;

/** Report and block, from the flag in the header. */
function Safety({ chat, onChanged, onGone }: { chat: Conversation; onChanged: () => void; onGone: () => void }) {
  const [ask, setAsk] = useState<'report' | 'block' | null>(null);
  const person = chat.kind === 'BUY_SELL';
  if (person ? !chat.peerUserId : !chat.vendorId) return null;

  const run = async (work: () => Promise<unknown>, done: string, after: () => void) => {
    setAsk(null);
    try {
      await work();
      toast.success(done);
      after();
    } catch (e) {
      toast.error((e as Error).message);
    }
  };
  const report = (reason: string) =>
    run(
      () => (person
        ? api('/marketplace/reports', { method: 'POST', body: { conversationId: chat.id, reason } })
        : api('/reports', { method: 'POST', body: { vendorId: chat.vendorId, reason, details: 'Reported from chat.' } })),
      'Report sent. Our team will review it.',
      () => {},
    );
  const block = () =>
    run(
      () => api(person ? `/users/${chat.peerUserId}/block` : `/conversations/${chat.id}/block`, { method: 'POST' }),
      `${chat.vendorName} blocked.`,
      person ? onChanged : onGone,
    );
  const unblock = () => run(() => api(`/users/${chat.peerUserId}/block`, { method: 'DELETE' }), `${chat.vendorName} unblocked.`, onChanged);

  return (
    <>
      <DropdownMenu>
        <DropdownMenuTrigger className="flex size-9 shrink-0 items-center justify-center rounded-full bg-white/15" aria-label="Report or block">
          <Flag aria-hidden className="size-4" />
        </DropdownMenuTrigger>
        <DropdownMenuContent align="end" className="w-52">
          <DropdownMenuItem onSelect={() => setAsk('report')}><Flag /> Report this chat</DropdownMenuItem>
          {person && chat.blockedByMe ? (
            <DropdownMenuItem onSelect={unblock}><Ban /> Unblock</DropdownMenuItem>
          ) : (
            <DropdownMenuItem onSelect={() => setAsk('block')} className="text-destructive"><Ban /> Block {chat.vendorName}</DropdownMenuItem>
          )}
        </DropdownMenuContent>
      </DropdownMenu>
      <Dialog open={ask !== null} onOpenChange={(open) => !open && setAsk(null)}>
        <DialogContent className="sm:max-w-sm">
          <DialogTitle>{ask === 'report' ? 'Why are you reporting this chat?' : `Block ${chat.vendorName}?`}</DialogTitle>
          {ask === 'report' ? (
            <div className="grid gap-2">
              <DialogDescription>Abusive, fraudulent or inappropriate.</DialogDescription>
              {(person ? PERSON_REASONS : SHOP_REASONS).map(([value, text]) => (
                <Button key={value} variant="outline" className="h-11 justify-start" onClick={() => report(value)}>{text}</Button>
              ))}
            </div>
          ) : (
            <>
              <DialogDescription>
                {person
                  ? 'Neither of you can message the other, and you will not see each other’s ads.'
                  : 'You will no longer see this chat or receive messages from this shop. Our team is notified and will review the shop.'}
              </DialogDescription>
              <div className="flex justify-end gap-2">
                <Button variant="outline" onClick={() => setAsk(null)}>Cancel</Button>
                <Button variant="destructive" onClick={block}>Block</Button>
              </div>
            </>
          )}
        </DialogContent>
      </Dialog>
    </>
  );
}

export function Thread({ chat, onBack, onChanged, onGone }: { chat: Conversation; onBack: () => void; onChanged: () => void; onGone: () => void }) {
  const { data, mutate } = useSWR<{ data: Message[] }>(`/conversations/${chat.id}/messages`, { refreshInterval: 5000, dedupingInterval: 0 });
  const [text, setText] = useState('');
  const list = useRef<HTMLDivElement>(null);
  const messages = data?.data ?? [];
  const count = data?.data.length;
  useEffect(() => {
    if (list.current) list.current.scrollTop = list.current.scrollHeight;
    if (count) api(`/conversations/${chat.id}/read`, { method: 'POST' }).catch(() => {});
  }, [chat.id, count]);

  const send = async (value: string) => {
    const body = value.trim();
    if (!body) return;
    setText('');
    try {
      await api(`/conversations/${chat.id}/messages`, { method: 'POST', body: { body } });
      await mutate();
      onChanged();
    } catch (e) {
      setText(body);
      toast.error((e as Error).message);
    }
  };

  const kind = chat.kind ?? 'SELLER';
  const canSend = kind === 'SELLER' || kind === 'SUPPORT' || (kind === 'BUY_SELL' && chat.canSend !== false) || (kind === 'ORDER' && !!chat.vendorId);
  const presence = chat.peerDetails ?? (kind !== 'SELLER' ? '' : chat.peerIsOnline ? 'Online' : chat.shopIsOpen === false ? 'Offline' : 'Shop open');
  const replies = canSend ? quickReplies(chat) : [];
  const action = 'flex size-9 shrink-0 items-center justify-center rounded-full bg-white/15';
  const who = (
    <>
      <Photo src={chat.vendorImageUrl} alt="" className="size-10 shrink-0 rounded-full bg-white" sizes="40px" />
      <span className="min-w-0">
        <span className="block truncate font-semibold">{chat.vendorName}</span>
        {presence && (
          <span className="flex items-center gap-1.5 truncate text-xs text-white/70">
            {chat.peerIsOnline && <span className="size-1.5 rounded-full bg-green-400" />}
            {presence}
          </span>
        )}
      </span>
    </>
  );

  return (
    <>
      <header className="flex items-center gap-2 bg-primary p-3 text-primary-foreground">
        <button type="button" className="flex size-9 shrink-0 items-center justify-center md:hidden" aria-label="Back to chats" onClick={onBack}><ArrowLeft className="size-5" /></button>
        {chat.vendorId ? (
          <Link href={`/shops/${chat.vendorId}/`} aria-label={`Open ${chat.vendorName}`} className="flex min-w-0 flex-1 items-center gap-3">{who}</Link>
        ) : (
          <div className="flex min-w-0 flex-1 items-center gap-3">{who}</div>
        )}
        {chat.vendorId && chat.vendorPhone && <a href={`tel:${chat.vendorPhone}`} aria-label="Call shop" className={action}><Phone aria-hidden className="size-4" /></a>}
        {chat.orderId && <Link href={`/orders/view/?id=${chat.orderId}`} aria-label="Order details" className={action}><Info aria-hidden className="size-4" /></Link>}
        <Safety chat={chat} onChanged={onChanged} onGone={onGone} />
      </header>

      {kind === 'BUY_SELL' && (
        <div className="border-b">
          {chat.listing && <ListingLine listing={chat.listing} />}
          <p className="bg-warning-bg px-3 py-2 text-xs">
            <b>Disclaimer:</b> Gloxal only connects buyers and sellers and does not verify listings or handle payments. Deal directly at your own discretion.
          </p>
        </div>
      )}

      <div ref={list} className="flex flex-1 flex-col overflow-y-auto bg-muted/60 p-3">
        {!data && <GridSkeleton count={2} />}
        {data && !messages.length && (
          <div className="m-auto flex flex-col items-center gap-2 p-4 text-center">
            {kind === 'SELLER' ? <img src="/img/app/chat.webp" alt="" className="w-52" /> : <MessageCircle className="size-12 text-primary" />}
            <p className="title-section">Chat with {chat.vendorName}</p>
            <p className="text-sm text-muted-foreground">{kind === 'SELLER' ? 'Ask about items, timings or prices.' : 'Send a message to begin the conversation.'}</p>
          </div>
        )}
        {messages.map((m, i) => {
          const mine = m.senderRole === 'CUSTOMER';
          const newDay = i === 0 || day(messages[i - 1].createdAt) !== day(m.createdAt);
          const grouped = messages[i + 1]?.senderRole === m.senderRole && day(messages[i + 1].createdAt) === day(m.createdAt);
          return (
            <div key={m.id} className={cn('flex flex-col', grouped ? 'mb-1' : 'mb-3')}>
              {newDay && <span className="mb-3 self-center rounded-full border bg-card px-3 py-1 text-[11px] font-medium text-muted-foreground shadow-sm">{day(m.createdAt)}</span>}
              {m.senderRole === 'SYSTEM' ? (
                <p className="flex max-w-[85%] items-start gap-2 self-center rounded-xl border border-brand/20 bg-warning-bg px-3 py-2 text-sm">
                  <Bell aria-hidden className="mt-0.5 size-4 shrink-0 text-brand" />
                  <span>{m.body}<span className="block text-[11px] text-muted-foreground">{time(m.createdAt)}</span></span>
                </p>
              ) : (
                <div className={cn('flex max-w-[80%] items-end gap-2', mine && 'self-end')}>
                  {!mine && (grouped ? <span className="w-7 shrink-0" /> : <Photo src={chat.vendorImageUrl} alt="" className="size-7 shrink-0 rounded-full" sizes="28px" />)}
                  <div className={cn('min-w-0 space-y-1 rounded-2xl px-3 py-2 text-sm shadow-sm', mine ? 'bg-primary text-white' : 'border bg-card', !grouped && (mine ? 'rounded-br-sm' : 'rounded-bl-sm'))}>
                    {m.listing && <span className="block w-60 overflow-hidden rounded-xl text-foreground"><ListingLine listing={m.listing} /></span>}
                    {m.mediaUrl && <Attachment source={m.mediaUrl} />}
                    {m.body && <p className="break-words whitespace-pre-wrap">{m.body}</p>}
                    <span className={cn('flex items-center justify-end gap-1 text-[10px]', mine ? 'text-white/70' : 'text-muted-foreground')}>
                      {time(m.createdAt)}
                      {mine && (m.isRead ? <CheckCheck aria-label="Seen" className="size-3 text-sky-300" /> : <Check aria-label="Sent" className="size-3" />)}
                    </span>
                  </div>
                </div>
              )}
            </div>
          );
        })}
      </div>

      {replies.length > 0 && (
        <div className="no-scrollbar flex gap-2 overflow-x-auto border-t px-3 py-2">
          {replies.map(([Icon, reply]) => (
            <button key={reply} type="button" onClick={() => send(reply)} className="flex shrink-0 items-center gap-1.5 rounded-xl border bg-card px-3 py-2 text-xs font-medium text-primary hover:bg-secondary">
              <Icon aria-hidden className="size-4 text-brand" />
              {reply}
            </button>
          ))}
        </div>
      )}
      {canSend ? (
        <form onSubmit={(e) => { e.preventDefault(); send(text); }} className="flex items-center gap-2 border-t bg-card p-3">
          <input aria-label="Message" placeholder="Type a message..." maxLength={4000} value={text} onChange={(e) => setText(e.target.value)} className="h-11 min-w-0 flex-1 rounded-full bg-muted px-4 text-sm outline-none focus:ring-2 focus:ring-primary/30" />
          <button type="submit" aria-label="Send" disabled={!text.trim()} className="flex size-11 shrink-0 items-center justify-center rounded-full bg-primary text-white disabled:opacity-40">
            <Send aria-hidden className="size-5" />
          </button>
        </form>
      ) : (
        <div className="flex items-center gap-3 border-t bg-card p-3 text-sm text-muted-foreground">
          <span className="flex size-8 shrink-0 items-center justify-center rounded-full bg-warning-bg"><Info aria-hidden className="size-4 text-brand" /></span>
          <p className="flex-1">
            {kind === 'BUY_SELL' ? (chat.blockedByMe ? 'You blocked this person.' : 'You can no longer send messages here.') : 'Automated order updates. Replies are not available for this thread.'}
          </p>
          {kind === 'ORDER' && chat.orderId && <Button asChild size="sm"><Link href={`/orders/view/?id=${chat.orderId}`}>Track order</Link></Button>}
        </div>
      )}
    </>
  );
}
