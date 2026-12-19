'use client';

import Image from 'next/image';
import { Copy, Star } from 'lucide-react';
import { useRouter, useSearchParams } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Checkbox } from '@/components/ui/checkbox';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { isExternal, label, mediaUrl, rupees, shortDate } from '@/lib/format';
import { payOnline } from '@/lib/razorpay';
import { uploadImage } from '@/lib/upload';
import type { OrderDetail } from '@/lib/types';
import { cn } from '@/lib/utils';
import { ErrorState, GridSkeleton } from '../shop/bits';
import { LoginGate } from './login-gate';
import { OrderProblems } from './order-problems';
import { startChat } from './shop-detail';

type Upi = { upiId: string; upiQrUrl: string | null; amountMinor: number; deepLink?: string; upiDeepLink?: string };

function UpiPayment({ order, onDone }: { order: OrderDetail; onDone: () => void }) {
  const { data, error } = useSWR<Upi>(`upi:${order.id}`, () => api<Upi>('/payments/direct-upi/instructions', { method: 'POST', body: { orderId: order.id } }));
  const [file, setFile] = useState<File | null>(null);
  const [agreed, setAgreed] = useState(false);
  const [busy, setBusy] = useState(false);
  if (error) return <p className="surface p-4 text-sm text-destructive">{error.message}</p>;
  if (!data) return <GridSkeleton count={1} />;
  const link = data.deepLink ?? data.upiDeepLink;
  const paid = async () => {
    setBusy(true);
    try {
      const screenshotAssetId = file ? (await uploadImage(file, 'payment_screenshot')).assetId : undefined;
      await api(`/orders/${order.id}/payment-confirmations`, { method: 'POST', body: { role: 'customer', screenshotAssetId } });
      toast.success('The seller has been told about your payment.');
      onDone();
    } catch (e) {
      toast.error((e as Error).message);
    } finally {
      setBusy(false);
    }
  };
  return (
    <section className="surface space-y-3 p-4">
      <h2 className="title-card">Pay {rupees(data.amountMinor)} to the seller</h2>
      <div className="flex items-center justify-between gap-3 rounded-lg border p-3">
        <div className="min-w-0">
          <p className="text-xs text-muted-foreground">UPI ID</p>
          <p className="truncate font-semibold">{data.upiId}</p>
        </div>
        <Button variant="outline" size="sm" onClick={() => navigator.clipboard.writeText(data.upiId).then(() => toast.success('UPI ID copied'))}><Copy /> Copy</Button>
      </div>
      {mediaUrl(data.upiQrUrl) && <Image src={mediaUrl(data.upiQrUrl)!} unoptimized={isExternal(mediaUrl(data.upiQrUrl)!)} alt="Seller's UPI QR code" width={220} height={220} className="mx-auto rounded-lg border" />}
      {link && <Button asChild variant="secondary" className="w-full md:hidden"><a href={link}>Open a UPI app</a></Button>}
      <div className="rounded-lg bg-warning-bg p-3 text-xs text-warning">
        <p className="font-semibold">Important before you pay</p>
        <ul className="ml-4 list-disc">
          <li>Payment is made directly to the seller.</li>
          <li>Gloxal does not hold or process this payment.</li>
          <li>Confirm product, price and delivery with the seller in chat.</li>
        </ul>
      </div>
      <label className="block text-sm">
        Payment screenshot (optional)
        <input type="file" accept="image/jpeg,image/png,image/webp" className="mt-1 block w-full text-sm" onChange={(e) => setFile(e.target.files?.[0] ?? null)} />
      </label>
      <label className="flex gap-2 text-sm"><Checkbox checked={agreed} onCheckedChange={(v) => setAgreed(v === true)} />I have read the above and have paid.</label>
      <Button className="h-11 w-full" disabled={!agreed || busy} onClick={paid}>{busy ? 'Sending…' : `I have paid ${rupees(data.amountMinor)}`}</Button>
    </section>
  );
}

function ReviewForm({ orderId, onDone }: { orderId: string; onDone: () => void }) {
  const [rating, setRating] = useState(0);
  const [comment, setComment] = useState('');
  const send = () =>
    api(`/orders/${orderId}/reviews`, { method: 'POST', body: { rating, comment: comment.trim() || undefined } }).then(
      () => { toast.success('Thank you for rating'); onDone(); },
      (e) => toast.error(e.message),
    );
  return (
    <section className="surface space-y-3 p-4">
      <h2 className="title-card">Rate this order</h2>
      <div className="flex gap-1">
        {[1, 2, 3, 4, 5].map((n) => (
          <button key={n} type="button" aria-label={`${n} stars`} aria-pressed={rating === n} onClick={() => setRating(n)} className="p-1">
            <Star className={cn('size-7 text-brand', n <= rating && 'fill-brand')} />
          </button>
        ))}
      </div>
      <Textarea aria-label="Comment" placeholder="Tell others how it went (optional)" value={comment} maxLength={1000} onChange={(e) => setComment(e.target.value)} />
      <Button disabled={!rating} onClick={send}>Submit rating</Button>
    </section>
  );
}

function Detail() {
  const params = useSearchParams();
  const router = useRouter();
  const id = params.get('id');
  const { data: order, error, mutate } = useSWR<OrderDetail>(id ? `/orders/${id}` : null, { refreshInterval: 15_000 });
  if (!order) return error || !id ? <ErrorState message={error?.message ?? 'Order not found'} retry={() => mutate()} /> : <GridSkeleton />;
  const can = (action: string) => order.actions.includes(action);
  const delivered = ['DELIVERED', 'COMPLETED'].includes(order.orderStatus);
  const unpaidOnline = order.paymentMode === 'RAZORPAY' && order.paymentStatus === 'PENDING' && !['CANCELLED', 'REJECTED'].includes(order.orderStatus);

  const cancel = async () => {
    if (!confirm('Cancel this order?')) return;
    await api(`/orders/${order.id}/cancel`, { method: 'POST', body: {} }).then(() => mutate(), (e) => toast.error(e.message));
  };
  const chat = () => startChat(order.vendorId).then((c) => router.push(`/messages/?c=${c.id}`), (e) => toast.error(e.message));

  return (
    <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1fr_340px]">
      <div className="space-y-4">
        <section className="surface p-4 sm:p-5">
          <h1 className="text-xl font-bold text-success">{params.get('placed') ? 'Order placed!' : label(order.orderStatus)}</h1>
          <p className="text-sm text-muted-foreground">#{order.orderNumber} from {order.shopName} • {shortDate(order.createdAt)}</p>
          {order.orderStatus === 'PENDING_VENDOR_ACCEPTANCE' && <p className="mt-2 rounded-lg bg-secondary p-3 text-sm">Waiting for the shop to confirm. This page updates by itself.</p>}
          <ol className="mt-4 space-y-3 border-l pl-4 text-sm">
            {order.timeline.map((t) => (
              <li key={`${t.toStatus}${t.createdAt}`} className="relative">
                <span className="absolute -left-[21px] top-1.5 size-2.5 rounded-full bg-success" />
                <span className="font-medium">{label(t.toStatus)}</span>
                <span className="ml-2 text-xs text-muted-foreground">{new Date(t.createdAt).toLocaleTimeString('en-IN', { hour: 'numeric', minute: '2-digit' })}</span>
                {t.reason && <p className="text-xs text-muted-foreground">{t.reason}</p>}
              </li>
            ))}
          </ol>
        </section>
        {can('mark_payment_sent') && <UpiPayment order={order} onDone={() => mutate()} />}
        {unpaidOnline && (
          <Button className="h-11 w-full" onClick={() => payOnline(order.id).then(() => mutate(), (e) => toast.error(e.message))}>Pay {rupees(order.totalAmountMinor)} now</Button>
        )}
        {delivered && !order.rating && <ReviewForm orderId={order.id} onDone={() => mutate()} />}
        {order.riderName && <p className="surface p-4 text-sm">Delivery by <b>{order.riderName}</b>{order.riderPhone && <> • <a className="underline" href={`tel:${order.riderPhone}`}>{order.riderPhone}</a></>}</p>}
        <OrderProblems order={order} onDone={() => mutate()} />
      </div>
      <aside className="surface h-fit space-y-3 p-4 text-sm">
        <h2 className="title-section">Bill</h2>
        {order.items.map((i) => <p key={i.id} className="flex justify-between gap-3"><span className="text-muted-foreground">{i.quantity} × {i.name}</span><span>{rupees(i.lineTotalMinor)}</span></p>)}
        <p className="flex justify-between border-t pt-3"><span className="text-muted-foreground">Delivery</span><span>{rupees(order.bill.deliveryFeeMinor)}</span></p>
        {order.bill.discountAmountMinor > 0 && <p className="flex justify-between text-success"><span>Discount</span><span>−{rupees(order.bill.discountAmountMinor)}</span></p>}
        <p className="flex justify-between border-t pt-3 text-base font-bold"><span>Total</span><span>{rupees(order.bill.totalAmountMinor)}</span></p>
        <p className="text-muted-foreground">{order.paymentMode === 'COD' ? 'Cash' : order.paymentMode === 'DIRECT_UPI' ? 'UPI to seller' : 'Online'} • {label(order.paymentStatus)}</p>
        <div className="grid gap-2 pt-1">
          <Button variant="secondary" onClick={chat}>Chat with seller</Button>
          {order.shopPhone && <Button asChild variant="outline"><a href={`tel:${order.shopPhone}`}>Call seller</a></Button>}
          {can('cancel_order') && <Button variant="outline" className="text-destructive" onClick={cancel}>Cancel order</Button>}
        </div>
      </aside>
    </div>
  );
}

export default function OrderDetailView() {
  return <LoginGate title="Log in to see this order"><Detail /></LoginGate>;
}
