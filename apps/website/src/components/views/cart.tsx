'use client';

import Link from 'next/link';
import { Store, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { useCart } from '@/lib/cart';
import { rupees } from '@/lib/format';
import { Empty, GridSkeleton, Photo, Price, QuantityControl } from '../shop/bits';

export default function CartView() {
  const { groups, count, totalMinor, ready, set, clearVendor } = useCart();
  if (!ready) return <GridSkeleton count={3} />;
  if (!count) {
    return <Empty art="orders" title="Your cart is empty" text="Add something from a shop near you." action={<Button asChild><Link href="/">Start shopping</Link></Button>} />;
  }
  const savings = groups.flatMap((g) => g.lines).reduce((sum, l) => sum + Math.max(0, l.mrpMinor - l.priceMinor) * l.quantity, 0);

  return (
    <div className="space-y-4">
      <div>
        <h1 className="title-page">My cart <span className="text-base font-normal text-muted-foreground">({count} item{count > 1 ? 's' : ''})</span></h1>
        {groups.length > 1 && <p className="text-sm text-muted-foreground">Items from {groups.length} shops. Each shop is a separate order.</p>}
      </div>
      <div className="grid grid-cols-1 gap-4 lg:grid-cols-[1fr_320px]">
        <div className="space-y-4">
          {groups.map((group) => (
            <section key={group.vendorId} className="surface overflow-hidden">
              <header className="flex items-center justify-between gap-2 border-b p-4">
                <Link href={`/shops/${group.vendorId}/`} className="flex items-center gap-2 font-semibold"><Store className="size-4" />{group.vendorName}</Link>
                <button type="button" className="text-xs text-muted-foreground underline" onClick={() => clearVendor(group.vendorId)}>Remove all</button>
              </header>
              <ul className="divide-y">
                {group.lines.map((line) => (
                  <li key={line.productId} className="flex gap-3 p-4">
                    <Photo src={line.imageUrl} alt="" className="size-20 shrink-0 rounded-lg sm:size-24" sizes="96px" />
                    <div className="flex min-w-0 flex-1 flex-col gap-2 sm:flex-row sm:items-center sm:justify-between">
                      <div className="min-w-0">
                        <Link href={`/products/${line.productId}/`} className="line-clamp-2 text-sm font-semibold">{line.name}</Link>
                        <Price minor={line.priceMinor} mrpMinor={line.mrpMinor} />
                      </div>
                      <div className="flex items-center gap-2">
                        <QuantityControl line={line} className="w-32" />
                        <Button variant="ghost" size="icon" aria-label={`Remove ${line.name}`} onClick={() => set(line, 0)}><Trash2 className="text-destructive" /></Button>
                      </div>
                    </div>
                  </li>
                ))}
              </ul>
              <footer className="flex flex-wrap items-center justify-between gap-3 border-t p-4">
                <p className="text-sm">Shop total <span className="ml-2 text-base font-bold">{rupees(group.subtotalMinor)}</span></p>
                <Button asChild className="h-11 w-full sm:w-auto"><Link href={`/checkout/?shop=${group.vendorId}`}>Checkout from {group.vendorName}</Link></Button>
              </footer>
            </section>
          ))}
        </div>
        <aside className="surface h-fit space-y-3 p-4 text-sm lg:sticky lg:top-32">
          <h2 className="title-section">Price summary</h2>
          {groups.map((g) => (
            <p key={g.vendorId} className="flex justify-between gap-3"><span className="truncate text-muted-foreground">{g.vendorName} ({g.lines.length})</span><span>{rupees(g.subtotalMinor)}</span></p>
          ))}
          <p className="flex justify-between border-t pt-3 text-base font-bold"><span>Total</span><span>{rupees(totalMinor)}</span></p>
          {savings > 0 && <p className="rounded-lg bg-success-bg px-3 py-2 font-medium text-success">You save {rupees(savings)}</p>}
          <p className="text-xs text-muted-foreground">Delivery charges are shown at checkout.</p>
          <Button asChild variant="outline" className="w-full"><Link href="/">Continue shopping</Link></Button>
        </aside>
      </div>
    </div>
  );
}
