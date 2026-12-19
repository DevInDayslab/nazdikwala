'use client';

import { useState } from 'react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { label, shortDate } from '@/lib/format';
import type { OrderDetail } from '@/lib/types';

/** Refunds the shop owes, disputes already raised, and raising a new one. */
export function OrderProblems({ order, onDone }: { order: OrderDetail; onDone: () => void }) {
  const [open, setOpen] = useState(false);
  const [reason, setReason] = useState('');
  const openDispute = order.disputes?.some((d) => d.status === 'OPEN');
  const canRaise = !openDispute && !['PENDING_VENDOR_ACCEPTANCE', 'CANCELLED', 'REJECTED'].includes(order.orderStatus);

  const send = (path: string, body: object, message: string) =>
    api(`/orders/${order.id}${path}`, { method: 'POST', body }).then(
      () => { toast.success(message); setOpen(false); setReason(''); onDone(); },
      (e) => toast.error(e.message),
    );

  if (!canRaise && !order.disputes?.length && !order.refunds?.length) return null;
  return (
    <section className="surface space-y-3 p-4 text-sm">
      {order.refunds?.map((r) => (
        <div key={r.id} className="flex flex-wrap items-center justify-between gap-2">
          <p>Refund of ₹{r.amount} • <b>{label(r.status)}</b></p>
          {r.status === 'PENDING' && <Button size="sm" variant="outline" onClick={() => send('/refunds/confirm', {}, 'Refund marked as received')}>I received it</Button>}
        </div>
      ))}
      {order.disputes?.map((d) => (
        <p key={d.id}><b>Dispute {label(d.status)}</b> • {shortDate(d.createdAt)}<br /><span className="text-muted-foreground">{d.reason}</span></p>
      ))}
      {canRaise &&
        (open ? (
          <div className="space-y-2">
            <Textarea aria-label="What went wrong" placeholder="Tell us what went wrong" maxLength={1000} value={reason} onChange={(e) => setReason(e.target.value)} />
            <div className="flex gap-2">
              <Button disabled={reason.trim().length < 3} onClick={() => send('/disputes', { reason: reason.trim() }, 'Your report was sent')}>Submit report</Button>
              <Button variant="ghost" onClick={() => setOpen(false)}>Close</Button>
            </div>
          </div>
        ) : (
          <button type="button" className="text-destructive underline" onClick={() => setOpen(true)}>Report a problem with this order</button>
        ))}
    </section>
  );
}
