import { api, tokens } from './api';
import { API_URL } from './format';
import { loadScript } from './otp';

export type RazorpayResult = {
  razorpay_order_id: string;
  razorpay_payment_id: string;
  razorpay_signature: string;
  razorpay_subscription_id?: string;
};

/** Opens Razorpay's sheet. Resolves null if the person closes it. */
export async function openRazorpay(options: Record<string, unknown>): Promise<RazorpayResult | null> {
  await loadScript('https://checkout.razorpay.com/v1/checkout.js');
  const Razorpay = (window as unknown as { Razorpay: new (o: Record<string, unknown>) => { open: () => void } }).Razorpay;
  const me = (await fetch(`${API_URL}/v1/me`, { headers: { Authorization: `Bearer ${tokens.get()?.accessToken}` } })
    .then((r): Promise<{ name?: string; email?: string; phone?: string }> | object => (r.ok ? r.json() : {}))
    .catch(() => ({}))) as { name?: string; email?: string; phone?: string };
  const prefill = { name: me.name ?? '', email: me.email ?? '', contact: me.phone ?? '' };
  return new Promise((resolve) => {
    new Razorpay({ name: 'Gloxal', prefill, theme: { color: '#12184a' }, ...options, handler: resolve, modal: { ondismiss: () => resolve(null) } }).open();
  });
}

export const signed = (r: RazorpayResult) => ({
  razorpayOrderId: r.razorpay_order_id,
  razorpayPaymentId: r.razorpay_payment_id,
  razorpaySignature: r.razorpay_signature,
});

/** Pays for a placed order and confirms it with the API. */
export async function payOnline(orderId: string): Promise<boolean> {
  const order = await api<{ razorpayOrderId: string; amountMinor: number; currency: string; keyId: string }>('/payments/razorpay/orders', { method: 'POST', body: { orderId } });
  const result = await openRazorpay({ key: order.keyId, order_id: order.razorpayOrderId, amount: order.amountMinor, currency: order.currency, description: 'Order payment' });
  if (!result) return false;
  await api('/payments/razorpay/verify', { method: 'POST', body: { orderId, ...signed(result) } });
  return true;
}
