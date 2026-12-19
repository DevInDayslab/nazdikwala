'use client';

import Image from 'next/image';
import Link from 'next/link';
import { Bike, CalendarDays, ChevronUp, CircleX, Copy, MessageCircle, Phone, Star, Store, Wallet } from 'lucide-react';
import { useRouter, useSearchParams } from 'next/navigation';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Checkbox } from '@/components/ui/checkbox';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { useCart } from '@/lib/cart';
import { isExternal, label, mediaUrl, rupees, shortDate } from '@/lib/format';
import { payOnline } from '@/lib/razorpay';
import { uploadImage } from '@/lib/upload';
import type { OrderDetail } from '@/lib/types';
import { cn } from '@/lib/utils';
import { ErrorState, GridSkeleton, Photo } from '../shop/bits';
import { OrderSteps } from '../shop/order-steps';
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
  const { set } = useCart();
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
  const reorder = () => {
    for (const i of order.items) {
      set({ productId: i.productId, name: i.name, imageUrl: i.imageUrl, priceMinor: i.unitPriceMinor, mrpMinor: i.mrpMinor, vendorId: order.vendorId, vendorName: order.shopName }, i.quantity);
    }
    router.push('/cart/');
  };

  const delivery = order.fulfillmentType !== 'SELF_PICKUP';
  const at = order.deliveryAddress;
  const address = typeof at === 'string' ? at : [at?.addressLine, at?.city, at?.postalCode].filter(Boolean).join(', ');
  const ended = ['CANCELLED', 'REJECTED', 'EXPIRED', 'DISPUTED'].includes(order.orderStatus);
  const blocked =
    order.orderStatus === 'PACKING' ? 'This order is already being packed'
      : order.orderStatus === 'OUT_FOR_DELIVERY' ? 'This order is already out for delivery'
        : delivered ? 'This order has already been completed'
          : ended ? `This order is already ${label(order.orderStatus).toLowerCase()}` : 'This order can no longer be cancelled';
  const payment = order.paymentMode === 'COD' ? (delivery ? 'Cash on delivery' : 'Pay at the shop') : order.paymentMode === 'DIRECT_UPI' ? 'UPI to shop' : 'Paid online';
  const items = order.items.reduce((sum, i) => sum + i.quantity, 0);
  const bill = order.bill;
  const rows = [['Item total', bill.subtotalMinor], ['Tax', bill.taxAmountMinor], ['Delivery fee', bill.deliveryFeeMinor], ['Platform fee', bill.platformFeeMinor]] as const;
  const chip = 'flex items-center gap-3 rounded-xl bg-[#eef0ff] px-4 py-3 text-sm font-medium text-[#4638b8]';
  const round = 'flex size-11 shrink-0 items-center justify-center rounded-full border bg-card text-primary shadow-sm';

  return (
    <div className="mx-auto grid max-w-5xl grid-cols-1 items-start gap-4 lg:grid-cols-2">
      <div className="flex items-center gap-3 lg:col-span-2">
        <div className="min-w-0 flex-1">
          <h1 className="title-page">{params.get('placed') ? 'Order placed!' : 'Your order'}</h1>
          <p className="truncate text-sm text-muted-foreground">{delivery ? `Delivering at | ${address || 'your address'}` : `Pickup from ${order.shopName}`}</p>
        </div>
        <button type="button" aria-label="Chat with seller" onClick={chat} className={round}><MessageCircle className="size-5" /></button>
      </div>

      <div className="min-w-0 space-y-4">
        <section className="surface space-y-3 p-4">
          {ended ? (
            <p className="rounded-xl bg-destructive/10 p-3 text-sm font-semibold text-destructive">{label(order.orderStatus)}</p>
          ) : (
            <OrderSteps status={order.orderStatus} delivery={delivery} />
          )}
          {order.orderStatus === 'PENDING_VENDOR_ACCEPTANCE' && <p className="rounded-lg bg-secondary p-3 text-sm">Waiting for the shop to confirm. This page updates by itself.</p>}
          {order.timeline.length > 0 && (
            <details className="text-sm">
              <summary className="cursor-pointer font-semibold text-primary">Order updates</summary>
              <ol className="mt-3 space-y-2">
                {order.timeline.map((t) => (
                  <li key={`${t.toStatus}${t.createdAt}`} className="flex justify-between gap-3">
                    <span>{label(t.toStatus)}{t.reason && <span className="block text-xs text-muted-foreground">{t.reason}</span>}</span>
                    <span className="shrink-0 text-xs text-muted-foreground">{new Date(t.createdAt).toLocaleTimeString('en-IN', { hour: 'numeric', minute: '2-digit' })}</span>
                  </li>
                ))}
              </ol>
            </details>
          )}
        </section>
        {order.riderName && (
          <div className="surface flex items-center gap-3 p-4 text-sm">
            <p className="min-w-0 flex-1">Delivery by <b>{order.riderName}</b></p>
            {order.riderPhone && <a className={round} aria-label={`Call ${order.riderName}`} href={`tel:${order.riderPhone}`}><Phone className="size-5" /></a>}
          </div>
        )}
        {can('mark_payment_sent') && <UpiPayment order={order} onDone={() => mutate()} />}
        {unpaidOnline && (
          <Button className="h-11 w-full" onClick={() => payOnline(order.id).then(() => mutate(), (e) => toast.error(e.message))}>Pay {rupees(order.totalAmountMinor)} now</Button>
        )}
        {delivered && !order.rating && <ReviewForm orderId={order.id} onDone={() => mutate()} />}
        <OrderProblems order={order} onDone={() => mutate()} />
      </div>

      <details open className="surface group min-w-0 p-4 lg:row-span-2">
        <summary className="cursor-pointer list-none">
          <span className="flex items-center justify-between title-section">Order Details<ChevronUp aria-hidden className="size-5 rotate-180 text-muted-foreground transition-transform group-open:rotate-0" /></span>
          <span className="block text-sm text-muted-foreground">Total Items: {items} · Bill Amount: <b className="text-primary">{rupees(bill.totalAmountMinor)}</b></span>
        </summary>
        <div className="mt-4 space-y-4">
          <div className="flex items-center gap-3 rounded-2xl border p-3">
            <Link href={`/shops/${order.vendorId}/`} className="flex min-w-0 flex-1 items-center gap-3">
              <Photo src={order.imageUrl} alt="" className="size-16 shrink-0 rounded-xl" sizes="64px" />
              <span className="min-w-0">
                <span className="line-clamp-2 font-semibold">{order.shopName}</span>
                {order.locality && <span className="block text-sm text-muted-foreground">{order.locality}</span>}
                {order.nazdikwalaId && <span className="block text-sm font-medium">Gloxal ID: {order.nazdikwalaId}</span>}
              </span>
            </Link>
            {order.shopPhone && <a href={`tel:${order.shopPhone}`} aria-label="Call shop" className={round}><Phone className="size-5" /></a>}
          </div>
          <ul className="space-y-3">
            {order.items.map((i) => (
              <li key={i.id} className="flex gap-3">
                <Photo src={i.imageUrl} alt="" className="size-20 shrink-0 rounded-xl" sizes="80px" />
                <Link href={`/products/${i.productId}/`} className="min-w-0 flex-1">
                  <span className="line-clamp-2 font-semibold">{i.name}</span>
                  <span className="mt-1 flex items-center gap-2 text-sm text-muted-foreground">
                    {i.isVeg !== undefined && <span aria-label={i.isVeg ? 'Veg' : 'Non veg'} className={cn('size-3.5 rounded-sm', i.isVeg ? 'bg-success' : 'bg-destructive')} />}
                    Qty {i.quantity}
                  </span>
                </Link>
                <span className="shrink-0 text-right">
                  {i.mrpMinor > i.unitPriceMinor && <s className="block text-xs text-muted-foreground">{rupees(i.mrpMinor * i.quantity)}</s>}
                  <b>{rupees(i.lineTotalMinor)}</b>
                </span>
              </li>
            ))}
          </ul>
          <dl className="space-y-2 border-t pt-3 text-sm">
            {rows.map(([text, value], i) => (value > 0 || i === 0) && (
              <div key={text} className="flex justify-between"><dt className="text-muted-foreground">{text}</dt><dd>{rupees(value)}</dd></div>
            ))}
            {bill.discountAmountMinor > 0 && <div className="flex justify-between text-success"><dt>Discount</dt><dd>−{rupees(bill.discountAmountMinor)}</dd></div>}
            <div className="flex justify-between text-base font-bold"><dt>Total</dt><dd>{rupees(bill.totalAmountMinor)}</dd></div>
          </dl>
          <div className="space-y-2">
            <p className={chip}>{delivery ? <Bike aria-hidden className="size-5" /> : <Store aria-hidden className="size-5" />}{delivery ? 'Shop delivery' : 'Pickup from shop'}</p>
            <p className={chip}><Wallet aria-hidden className="size-5 shrink-0" />{payment} · {label(order.paymentStatus)}</p>
            <p className={chip}><CalendarDays aria-hidden className="size-5" />{shortDate(order.createdAt)}</p>
          </div>
          <Button variant="secondary" className="h-12 w-full" onClick={reorder}>Reorder</Button>
        </div>
      </details>

      <div className="min-w-0 space-y-2 lg:col-start-1">
        <Button variant="outline" className="h-12 w-full" disabled={!can('cancel_order')} onClick={cancel}><CircleX /> Cancel order</Button>
        {!can('cancel_order') && <p className="text-xs text-muted-foreground">{blocked}</p>}
        <Button asChild variant="outline" className="h-12 w-full"><Link href="/help/">Need Help</Link></Button>
      </div>
    </div>
  );
}

export default function OrderDetailView() {
  return <LoginGate title="Log in to see this order"><Detail /></LoginGate>;
}
