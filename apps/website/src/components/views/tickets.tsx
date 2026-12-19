'use client';

import Image from 'next/image';
import QRCode from 'qrcode';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { api } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { label, rupees, shortDate } from '@/lib/format';
import { openRazorpay, signed } from '@/lib/razorpay';
import { Empty, GridSkeleton } from '../shop/bits';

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
  return data ? <Image src={data} alt="Entry QR code" width={160} height={160} unoptimized /> : null;
}

export function Tickets() {
  const { data, mutate } = useSWR<{ data?: Ticket[]; tickets?: Ticket[] } | Ticket[]>('/me/tickets');
  if (!data) return <GridSkeleton count={2} />;
  const list = Array.isArray(data) ? data : (data.data ?? data.tickets ?? []);
  if (!list.length) return <Empty art="inbox" title="No event tickets" />;
  const cancel = async (id: string) => {
    if (!confirm('Cancel this ticket?')) return;
    await api(`/me/tickets/${id}/cancel`, { method: 'POST' }).then(() => mutate(), (e) => toast.error(e.message));
  };
  return (
    <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
      {list.map((t) => {
        const startsAt = t.event?.startsAt ?? t.startsAt;
        return (
          <li key={t.id} className="surface flex flex-col items-center gap-2 p-4 text-center text-sm">
            <p className="font-semibold">{t.event?.title ?? t.eventTitle}</p>
            <p className="text-muted-foreground">{[t.event?.venueName ?? t.venueName, startsAt && shortDate(startsAt)].filter(Boolean).join(' • ')}</p>
            {t.status === 'CONFIRMED' && <Qr text={t.qrPayload ?? t.ticketCode} />}
            <p className="font-mono text-xs">{t.ticketCode}</p>
            <p>{label(t.status)}</p>
            {t.status === 'CONFIRMED' && <Button size="sm" variant="outline" onClick={() => cancel(t.id)}>Cancel ticket</Button>}
          </li>
        );
      })}
    </ul>
  );
}
