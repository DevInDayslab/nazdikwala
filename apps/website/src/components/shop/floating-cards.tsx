'use client';

/* The app's two floating cards: the order on its way, and the cart. */
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { ChevronRight, ShoppingBag, X } from 'lucide-react';
import { useState } from 'react';
import useSWR from 'swr';
import { useAuth } from '@/lib/auth';
import { useCart } from '@/lib/cart';
import { rupees } from '@/lib/format';
import { cn } from '@/lib/utils';
import { Photo } from './bits';

type Row = { id: string; orderNumber: string; orderStatus: string; vendorName?: string; shopName?: string };

const HEADLINES: Record<string, string> = {
  INITIATED: 'Order placed',
  PENDING_VENDOR_ACCEPTANCE: 'Waiting for the shop',
  CONFIRMED: 'Order confirmed',
  PACKING: 'Packing your order',
  OUT_FOR_DELIVERY: 'Out for delivery',
};
// Pages with their own bottom actions.
const HIDDEN = ['/checkout', '/messages', '/login', '/orders/view'];

export function FloatingCards() {
  const path = usePathname().replace(/(.)\/$/, '$1');
  const { signedIn } = useAuth();
  const { lines, count, totalMinor } = useCart();
  const orders = useSWR<{ data?: Row[] } | Row[]>(signedIn ? '/orders' : null, { refreshInterval: 20_000 });
  const [dismissed, setDismissed] = useState('');
  if (HIDDEN.some((p) => path.startsWith(p))) return null;

  const list = Array.isArray(orders.data) ? orders.data : (orders.data?.data ?? []);
  const active = list.find((o) => HEADLINES[o.orderStatus]);
  // Dismissed until the order moves on.
  const order = active && dismissed !== `${active.id}:${active.orderStatus}` ? active : null;
  const cart = count > 0 && path !== '/cart';
  if (!order && !cart) return null;

  return (
    <>
      {/* Room to scroll the page's end clear of the cards. */}
      <div aria-hidden className={order && cart ? 'h-36' : 'h-20'} />
      <div className={cn('pointer-events-none fixed inset-x-0 z-20 flex flex-col items-center gap-2 px-3 md:bottom-5', path.startsWith('/products/') ? 'bottom-[8.75rem]' : 'bottom-[4.5rem]')}>
        {order && (
          <div className="pointer-events-auto flex w-full max-w-sm items-center gap-1 rounded-full bg-primary p-1.5 text-white shadow-xl">
            <Link href={`/orders/view/?id=${order.id}`} className="flex min-w-0 flex-1 items-center gap-3">
              <span className="flex size-11 shrink-0 items-center justify-center rounded-full bg-white text-primary"><ShoppingBag aria-hidden className="size-5" /></span>
              <span className="min-w-0 flex-1 leading-tight">
                <span className="block truncate text-sm font-semibold">{order.vendorName ?? order.shopName ?? order.orderNumber}</span>
                <span className="block truncate text-xs text-white/75">{HEADLINES[order.orderStatus]}</span>
              </span>
              <ChevronRight aria-hidden className="size-5 shrink-0" />
            </Link>
            <button type="button" aria-label="Hide order card" onClick={() => setDismissed(`${order.id}:${order.orderStatus}`)} className="flex size-9 shrink-0 items-center justify-center rounded-full text-white/70 hover:bg-white/15">
              <X className="size-4" />
            </button>
          </div>
        )}
        {cart && (
          <Link href="/cart/" className="pointer-events-auto flex max-w-sm items-center gap-3 rounded-full bg-primary p-1.5 pr-1.5 text-white shadow-xl">
            <span className="flex -space-x-5 pl-0.5">
              {lines.slice(-3).map((l) => <Photo key={l.productId} src={l.imageUrl} alt="" className="size-11 shrink-0 rounded-full border-2 border-primary" sizes="44px" />)}
            </span>
            <span className="leading-tight">
              <span className="block text-sm font-semibold">View cart</span>
              <span className="block whitespace-nowrap text-xs text-white/75">{count} {count === 1 ? 'item' : 'items'} • {rupees(totalMinor)}</span>
            </span>
            <span className="ml-2 flex size-9 shrink-0 items-center justify-center rounded-full bg-brand"><ChevronRight aria-hidden className="size-5" /></span>
          </Link>
        )}
      </div>
    </>
  );
}
