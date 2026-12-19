'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { ArrowLeft, ChevronRight, Ticket as TicketIcon } from 'lucide-react';
import QRCode from 'qrcode';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { label, rupees, shortDate } from '@/lib/format';
import { openRazorpay, signed } from '@/lib/razorpay';
import { cn } from '@/lib/utils';
import { Empty, ErrorState, GridSkeleton } from '../shop/bits';

type Purchase = { captured: boolean; razorpayOrderId: string | null; amountMinor: number; currency: string; keyId: string };
type Ticket = { id: string; ticketCode: string; qrPayload?: string; status: string; eventTitle?: string; venueName?: string; startsAt?: string; event?: { title: string; venueName: string; startsAt: string } };

export function BuyTicket({ eventId, priceMinor }: { eventId: string; priceMinor: number }) {
  const { requireAuth } = useAuth();
  const [quantity, setQuantity] = useState(1);
  const [busy, setBusy] = useState(false);
  const buy = () =>
    requireAuth(async () => {
      setBusy(true);
      try {
        const purchase = await api<Purchase>(`/events/${eventId}/tickets`, { method: 'POST', body: { quantity } });
        if (!purchase.captured) {
          const paid = await openRazorpay({ key: purchase.keyId, order_id: purchase.razorpayOrderId, amount: purchase.amountMinor, currency: purchase.currency });
          if (!paid) return;
          await api('/me/tickets/verify', { method: 'POST', body: signed(paid) });
        }
        toast.success('Ticket booked. Find it under My account → Tickets.');
      } catch (e) {
        toast.error((e as Error).message);
      } finally {
        setBusy(false);
      }
    });
  return (
    <div className="flex items-center gap-2">
      <select aria-label="Number of tickets" value={quantity} onChange={(e) => setQuantity(Number(e.target.value))} className="h-10 rounded-md border bg-card px-2 text-sm">
        {[1, 2, 3, 4, 5, 6].map((n) => <option key={n} value={n}>{n}</option>)}
      </select>
      <Button className="h-10 flex-1" disabled={busy} onClick={buy}>
        {busy ? 'Booking…' : priceMinor ? `Buy • ${rupees(priceMinor * quantity)}` : 'Get ticket'}
      </Button>
    </div>
  );
}

function Qr({ text }: { text: string }) {
  const { data } = useSWR(`qr:${text}`, () => QRCode.toDataURL(text, { width: 320, margin: 1 }));
  return data ? <Image src={data} alt="Entry QR code" width={200} height={200} unoptimized /> : null;
}

type EventTicket = Ticket & { eventId?: string };

const when = (t: Ticket) => t.event?.startsAt ?? t.startsAt;
const title = (t: Ticket) => t.event?.title ?? t.eventTitle ?? 'Event';
const venue = (t: Ticket) => t.event?.venueName ?? t.venueName;

function Status({ status }: { status: string }) {
  return <span className={cn('shrink-0 rounded-full px-2.5 py-1 text-xs font-semibold', status === 'CONFIRMED' ? 'bg-success/10 text-success' : 'bg-muted text-muted-foreground')}>{label(status)}</span>;
}

function TicketDetail({ id }: { id: string }) {
  const { data: ticket, error, mutate } = useSWR<EventTicket>(`/me/tickets/${id}`);
  if (error) return <ErrorState message={error.message} retry={() => mutate()} />;
  if (!ticket) return <GridSkeleton count={1} />;
  const start = when(ticket);
  const cancel = async () => {
    if (!confirm('Cancel this ticket?')) return;
    await api(`/me/tickets/${id}/cancel`, { method: 'POST' }).then(() => mutate(), (e) => toast.error(e.message));
  };
  return (
    <div className="mx-auto max-w-md space-y-3">
      <Link href="/account/?tab=tickets" className="inline-flex items-center gap-1.5 text-sm font-medium"><ArrowLeft className="size-4" /> All tickets</Link>
      <div className="surface overflow-hidden">
        <Link href="/events/" className="flex items-center gap-3 bg-secondary p-4">
          <TicketIcon aria-hidden className="size-6 shrink-0 text-brand" />
          <span className="min-w-0 flex-1">
            <span className="line-clamp-2 font-semibold">{title(ticket)}</span>
            <span className="block text-sm text-muted-foreground">{venue(ticket) ? `${venue(ticket)} · View events` : 'View events'}</span>
          </span>
          <ChevronRight aria-hidden className="size-5 shrink-0 text-muted-foreground" />
        </Link>
        <div className="flex items-center justify-between gap-3 px-5 pt-4">
          <div className="min-w-0">
            <p className="text-xs text-muted-foreground">Ticket code</p>
            <p className="break-all font-mono text-sm font-bold tracking-wide">{ticket.ticketCode}</p>
          </div>
          <Status status={ticket.status} />
        </div>
        {start && <p className="px-5 pt-2 text-sm text-muted-foreground">{shortDate(start)} · {new Date(start).toLocaleTimeString('en-IN', { hour: 'numeric', minute: '2-digit' })}</p>}
        <hr className="mx-5 my-4 border-t-2 border-dashed" />
        {ticket.status === 'CONFIRMED' || ticket.status === 'USED' ? (
          <div className={cn('mx-auto w-fit rounded-2xl border p-3', ticket.status === 'USED' && 'opacity-40')}><Qr text={ticket.qrPayload ?? ticket.ticketCode} /></div>
        ) : (
          <p className="px-5 text-center text-sm font-medium text-destructive">This ticket is no longer valid.</p>
        )}
        <p className="px-6 pb-5 pt-3 text-center text-sm text-muted-foreground">Show this QR at the gate. Each person needs their own ticket.</p>
      </div>
      {ticket.status === 'CONFIRMED' && <Button variant="outline" className="h-11 w-full text-destructive" onClick={cancel}>Cancel ticket</Button>}
    </div>
  );
}

export function Tickets() {
  const id = useSearchParams().get('ticket');
  return id ? <TicketDetail id={id} /> : <TicketList />;
}

function TicketList() {
  const { data } = useSWR<{ data?: Ticket[]; tickets?: Ticket[] } | Ticket[]>('/me/tickets');
  if (!data) return <GridSkeleton count={2} />;
  const list = Array.isArray(data) ? data : (data.data ?? data.tickets ?? []);
  if (!list.length) return <Empty art="inbox" title="No event tickets" />;
  return (
    <ul className="grid grid-cols-1 gap-3 md:grid-cols-2">
      {list.map((t) => {
        const start = when(t);
        return (
          <li key={t.id}>
            <Link href={`/account/?tab=tickets&ticket=${t.id}`} className="surface flex items-center gap-3 p-4 text-sm transition-shadow hover:shadow-md">
              <span className="flex size-12 shrink-0 items-center justify-center rounded-xl bg-warning-bg text-brand"><TicketIcon aria-hidden className="size-6" /></span>
              <span className="min-w-0 flex-1">
                <span className="line-clamp-2 font-semibold">{title(t)}</span>
                <span className="block truncate text-muted-foreground">{[venue(t), start && shortDate(start)].filter(Boolean).join(' • ')}</span>
                <span className="block truncate font-mono text-xs text-muted-foreground">{t.ticketCode}</span>
              </span>
              <Status status={t.status} />
              <ChevronRight aria-hidden className="size-4 shrink-0 text-muted-foreground" />
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
