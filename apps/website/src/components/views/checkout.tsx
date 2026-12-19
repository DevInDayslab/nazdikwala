'use client';

import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { useRef, useState } from 'react';
import useSWR, { useSWRConfig } from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { RadioGroup, RadioGroupItem } from '@/components/ui/radio-group';
import { Textarea } from '@/components/ui/textarea';
import { api } from '@/lib/api';
import { useCart, type CartGroup } from '@/lib/cart';
import { rupees } from '@/lib/format';
import { payOnline } from '@/lib/razorpay';
import type { Address, OrderSummary, ShopDetail } from '@/lib/types';
import { cn } from '@/lib/utils';
import { Empty, GridSkeleton } from '../shop/bits';
import { AddressForm } from './addresses';
import { LoginGate } from './login-gate';

export default function CheckoutView() {
  const shopId = useSearchParams().get('shop');
  const { groups, ready } = useCart();
  const group = groups.find((g) => g.vendorId === shopId) ?? (shopId ? undefined : groups[0]);
  const placed = useRef(false);
  if (!ready) return <GridSkeleton count={3} />;
  if (!group && !placed.current) {
    return <Empty art="orders" title="Nothing to check out" action={<Button asChild><Link href="/cart/">View cart</Link></Button>} />;
  }
  return (
    <LoginGate title="Log in to place your order">
      {group && <Checkout group={group} onPlaced={() => (placed.current = true)} />}
    </LoginGate>
  );
}

function Step({ n, title, children }: { n: number; title: string; children: React.ReactNode }) {
  return (
    <section className="surface space-y-3 p-4 sm:p-5">
      <h2 className="flex items-center gap-2 title-card">
        <span className="flex size-6 items-center justify-center rounded-full bg-primary text-xs text-white">{n}</span>
        {title}
      </h2>
      {children}
    </section>
  );
}

function Choice({ value, selected, title, text, disabled }: { value: string; selected: string; title: string; text: string; disabled?: boolean }) {
  return (
    <label className={cn('flex cursor-pointer items-start gap-3 rounded-xl border p-3', selected === value && 'border-primary bg-secondary', disabled && 'cursor-not-allowed opacity-50')}>
      <RadioGroupItem value={value} disabled={disabled} className="mt-0.5" />
      <span>
        <span className="block text-sm font-semibold">{title}</span>
        <span className="block text-xs text-muted-foreground">{text}</span>
      </span>
    </label>
  );
}

function Checkout({ group, onPlaced }: { group: CartGroup; onPlaced: () => void }) {
  const router = useRouter();
  const cart = useCart();
  const { mutate } = useSWRConfig();
  const shop = useSWR<ShopDetail>(`/vendors/${group.vendorId}`).data;
  const addresses = useSWR<{ data: Address[] } | Address[]>('/me/addresses');
  const list = Array.isArray(addresses.data) ? addresses.data : (addresses.data?.data ?? []);

  const [fulfillment, setFulfillment] = useState('SELF_PICKUP');
  const [payment, setPayment] = useState('COD');
  const [picked, setPicked] = useState('');
  const [adding, setAdding] = useState(false);
  const [notes, setNotes] = useState('');
  const [code, setCode] = useState('');
  const [coupon, setCoupon] = useState<{ code: string; discountMinor: number; payment: string; subtotal: number } | null>(null);
  const [busy, setBusy] = useState(false);
  // One key per attempt at this order, so a repeated tap cannot place it twice.
  const attempt = useRef<string | null>(null);

  const delivering = fulfillment === 'VENDOR_DELIVERY';
  const addressId = picked || list.find((a) => a.isDefault)?.id || list[0]?.id || '';
  const deliveryFee = delivering ? (shop?.deliveryFeeMinor ?? 0) : 0;
  const applied = coupon && coupon.payment === payment && coupon.subtotal === group.subtotalMinor ? coupon : null;
  const total = Math.max(0, group.subtotalMinor + deliveryFee - (applied?.discountMinor ?? 0));

  const applyCoupon = async () => {
    try {
      const result = await api<{ discountMinor?: number; discountAmountMinor?: number }>('/coupons/validate', {
        method: 'POST',
        body: { code, vendorId: group.vendorId, subtotalMinor: group.subtotalMinor, deliveryFeeMinor: deliveryFee, paymentMode: payment },
      });
      setCoupon({ code, discountMinor: result.discountMinor ?? result.discountAmountMinor ?? 0, payment, subtotal: group.subtotalMinor });
      toast.success('Coupon applied');
    } catch (e) {
      setCoupon(null);
      toast.error((e as Error).message);
    }
  };

  const place = async () => {
    setBusy(true);
    attempt.current ??= crypto.randomUUID();
    try {
      await api('/cart', { method: 'PUT', body: { vendorId: group.vendorId, items: group.lines.map((l) => ({ productId: l.productId, quantity: l.quantity })) } });
      const { order } = await api<{ order: OrderSummary }>('/orders', {
        method: 'POST',
        headers: { 'Idempotency-Key': attempt.current },
        body: {
          vendorId: group.vendorId,
          fulfillmentType: fulfillment,
          paymentMode: payment,
          customerAddressId: delivering ? addressId : undefined,
          customerNotes: notes.trim() || undefined,
          couponCode: applied?.code,
        },
      });
      onPlaced();
      if (payment === 'RAZORPAY') {
        await payOnline(order.id).catch((e) => toast.error(e.message));
      }
      cart.clearVendor(group.vendorId);
      mutate((key) => typeof key === 'string' && key.startsWith('/orders'));
      router.replace(`/orders/view/?id=${order.id}&placed=1`);
    } catch (e) {
      attempt.current = null;
      toast.error((e as Error).message);
      setBusy(false);
    }
  };

  return (
    <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1fr_340px]">
      <div className="space-y-4">
        <h1 className="title-page">Checkout</h1>
        <Step n={1} title="How do you want to receive it?">
          <RadioGroup value={fulfillment} onValueChange={setFulfillment} className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <Choice value="SELF_PICKUP" selected={fulfillment} title="Pickup by self" text="Collect from the shop. No charges." />
            <Choice value="VENDOR_DELIVERY" selected={fulfillment} title="Delivery by seller" disabled={!shop?.supportsDelivery} text={!shop ? 'Checking…' : !shop.supportsDelivery ? 'This shop does not deliver.' : shop.deliveryFeeMinor ? `${rupees(shop.deliveryFeeMinor)} delivery` : 'Free delivery'} />
          </RadioGroup>
          {delivering && (
            <div className="space-y-2">
              {!addresses.data ? <GridSkeleton count={1} /> : (
                <RadioGroup value={addressId} onValueChange={setPicked} className="gap-2">
                  {list.map((a) => (
                    <Choice key={a.id} value={a.id} selected={addressId} title={a.label} text={[a.addressLine, a.landmark, a.city, a.postalCode].filter(Boolean).join(', ')} />
                  ))}
                </RadioGroup>
              )}
              {adding || (addresses.data && !list.length) ? (
                <AddressForm onSaved={(a) => { addresses.mutate(); setPicked(a.id); setAdding(false); }} />
              ) : (
                <Button variant="outline" onClick={() => setAdding(true)}>Add new address</Button>
              )}
            </div>
          )}
        </Step>
        <Step n={2} title="Payment">
          <RadioGroup value={payment} onValueChange={setPayment} className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            <Choice value="COD" selected={payment} title={delivering ? 'Cash on delivery' : 'Pay at the shop'} text="Pay when you receive it." />
            <Choice value="DIRECT_UPI" selected={payment} title="UPI to seller" text="Pay after the shop accepts." />
            <Choice value="RAZORPAY" selected={payment} title="Pay online" text="Card, UPI or net banking." />
          </RadioGroup>
          {payment === 'DIRECT_UPI' && <p className="rounded-lg bg-warning-bg p-3 text-xs text-warning">Payment goes directly to the seller. Gloxal does not hold this money.</p>}
        </Step>
        <Step n={3} title="Note for the shop">
          <Textarea aria-label="Note for the shop" placeholder="Optional" maxLength={500} value={notes} onChange={(e) => setNotes(e.target.value)} />
        </Step>
      </div>

      <aside className="surface h-fit space-y-3 p-4 text-sm lg:sticky lg:top-32">
        <h2 className="title-section">{group.vendorName}</h2>
        {group.lines.map((l) => (
          <p key={l.productId} className="flex justify-between gap-3"><span className="truncate text-muted-foreground">{l.quantity} × {l.name}</span><span>{rupees(l.priceMinor * l.quantity)}</span></p>
        ))}
        <div className="flex gap-2 border-t pt-3">
          <Input aria-label="Coupon code" placeholder="Coupon code" value={code} onChange={(e) => setCode(e.target.value.toUpperCase())} />
          <Button variant="outline" disabled={!code.trim()} onClick={applyCoupon}>Apply</Button>
        </div>
        <p className="flex justify-between"><span className="text-muted-foreground">Delivery</span><span>{deliveryFee ? rupees(deliveryFee) : 'Free'}</span></p>
        {applied && <p className="flex justify-between text-success"><span>Coupon {applied.code}</span><span>−{rupees(applied.discountMinor)}</span></p>}
        <p className="flex justify-between border-t pt-3 text-base font-bold"><span>To pay</span><span className="text-success">{rupees(total)}</span></p>
        <Button className="h-12 w-full" disabled={busy || (delivering && !addressId)} onClick={place}>{busy ? 'Placing order…' : 'Place order'}</Button>
      </aside>
    </div>
  );
}
