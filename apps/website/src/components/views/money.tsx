'use client';

/* Wallet top up and Premium. */
import Link from 'next/link';
import { Check, Crown } from 'lucide-react';
import { useState } from 'react';
import useSWR from 'swr';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { api } from '@/lib/api';
import { rupees, shortDate } from '@/lib/format';
import { openRazorpay, signed } from '@/lib/razorpay';
import { GridSkeleton } from '../shop/bits';
import { LoginGate } from './login-gate';

type Wallet = { balanceMinor: number; transactions: { id: string; type?: string; amountMinor: number; description?: string; createdAt: string }[] };
type Subscription = { isPremium: boolean; subscription: { currentPeriodEnd?: string | null; status?: string } | null; plans: { id: string; name: string; description: string | null; priceMinor: number; billingPeriod: string }[] };

export function WalletPanel() {
  const { data, mutate } = useSWR<Wallet>('/me/wallet');
  const [busy, setBusy] = useState(false);
  if (!data) return <GridSkeleton count={1} />;
  const topUp = async (amountMinor: number) => {
    setBusy(true);
    try {
      const order = await api<{ razorpayOrderId: string; amountMinor: number; currency: string; keyId: string }>('/me/wallet/top-ups', { method: 'POST', body: { amountMinor } });
      const paid = await openRazorpay({ key: order.keyId, order_id: order.razorpayOrderId, amount: order.amountMinor, currency: order.currency });
      if (!paid) return void toast('Payment cancelled');
      await api('/me/wallet/top-ups/verify', { method: 'POST', body: signed(paid) });
      toast.success('Money added');
      await mutate();
    } catch (e) {
      toast.error((e as Error).message);
    } finally {
      setBusy(false);
    }
  };
  return (
    <div className="surface max-w-md space-y-3 p-4 text-sm">
      <p className="text-muted-foreground">Wallet balance</p>
      <p className="text-3xl font-bold">{rupees(data.balanceMinor)}</p>
      <div className="flex gap-2">
        {[10000, 25000, 50000].map((amount) => <Button key={amount} variant="outline" disabled={busy} onClick={() => topUp(amount)}>+ {rupees(amount)}</Button>)}
      </div>
      <ul className="divide-y">
        {data.transactions.map((t) => (
          <li key={t.id} className="flex justify-between gap-3 py-2"><span>{t.description ?? t.type}<br /><span className="text-xs text-muted-foreground">{shortDate(t.createdAt)}</span></span><b>{rupees(t.amountMinor)}</b></li>
        ))}
      </ul>
    </div>
  );
}

const perks = [
  'Explore further: free covers 1 km, Premium 5–50 km',
  'Every shop nearby, with no 10-shop limit',
  'Price history and nearby seller comparison',
  'Save any number of shops, products and events',
];

function Premium() {
  const { data, mutate } = useSWR<Subscription>('/me/subscription');
  const [busy, setBusy] = useState(false);
  if (!data) return <GridSkeleton count={1} />;
  const plan = data.plans[0];
  const run = async (work: () => Promise<unknown>) => {
    setBusy(true);
    try {
      await work();
      await mutate();
    } catch (e) {
      toast.error((e as Error).message);
    } finally {
      setBusy(false);
    }
  };
  const online = () =>
    run(async () => {
      const start = await api<{ razorpaySubscriptionId: string; keyId: string; alreadyActive: boolean }>('/me/subscriptions', { method: 'POST' });
      if (start.alreadyActive) return;
      const paid = await openRazorpay({ key: start.keyId, subscription_id: start.razorpaySubscriptionId, description: 'Gloxal Premium' });
      if (!paid) return void toast('Payment cancelled');
      await api('/me/subscriptions/verify', { method: 'POST', body: { razorpaySubscriptionId: paid.razorpay_subscription_id, razorpayPaymentId: paid.razorpay_payment_id, razorpaySignature: paid.razorpay_signature } });
      toast.success('Welcome to Premium');
    });
  const wallet = () =>
    run(() => api('/me/subscriptions/pay-with-wallet', { method: 'POST', headers: { 'Idempotency-Key': crypto.randomUUID() } }).then(() => toast.success('Welcome to Premium')));
  const cancel = () => {
    if (confirm('Cancel Premium?')) run(() => api('/me/subscriptions/cancel', { method: 'POST' }));
  };
  return (
    <div className="surface mx-auto max-w-md space-y-4 p-6 text-center">
      <Crown className="mx-auto size-10 text-brand" />
      <h1 className="title-page">Gloxal Premium</h1>
      <ul className="space-y-1.5 text-left text-sm">{perks.map((p) => <li key={p} className="flex gap-2"><Check className="size-4 text-success" />{p}</li>)}</ul>
      {data.isPremium ? (
        <>
          <p className="rounded-lg bg-success-bg p-3 text-sm text-success">You are on Premium{data.subscription?.currentPeriodEnd ? ` until ${shortDate(data.subscription.currentPeriodEnd)}` : ''}.</p>
          <Button variant="outline" disabled={busy} onClick={cancel}>Cancel Premium</Button>
        </>
      ) : plan ? (
        <>
          <p className="text-3xl font-bold">{rupees(plan.priceMinor)}<span className="text-sm font-normal text-muted-foreground"> / {plan.billingPeriod.toLowerCase()}</span></p>
          <Button className="h-11 w-full" disabled={busy} onClick={online}>Pay {rupees(plan.priceMinor)} with Razorpay</Button>
          <p className="text-xs text-muted-foreground">Razorpay · Auto-renew on. Cancel any time.</p>
          <Button variant="outline" className="w-full" disabled={busy} onClick={wallet}>Pay one month from wallet</Button>
          <Link href="/account/?tab=wallet" className="text-sm underline">Add money to wallet</Link>
        </>
      ) : (
        <p className="text-sm text-muted-foreground">Premium is not available right now.</p>
      )}
    </div>
  );
}

export function PremiumView() {
  return <LoginGate title="Log in to get Premium"><Premium /></LoginGate>;
}
