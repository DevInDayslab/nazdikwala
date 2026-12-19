'use client';

/* Small pieces every storefront page shares: photos, prices, states and the quantity stepper. */
import Image from 'next/image';
import Link from 'next/link';
import { BadgeCheck, MapPin, Minus, Plus, Star } from 'lucide-react';
import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { useCart, type CartLine } from '@/lib/cart';
import { isExternal, mediaUrl, rupees } from '@/lib/format';
import { useLocation } from '@/lib/location';
import { cn } from '@/lib/utils';

export function Photo({
  src,
  alt,
  className,
  sizes = '(max-width: 640px) 50vw, 240px',
  priority,
  contain,
}: {
  src: string | null | undefined;
  alt: string;
  className?: string;
  sizes?: string;
  priority?: boolean;
  contain?: boolean;
}) {
  const [failed, setFailed] = useState<string | null>(null);
  const url = mediaUrl(src);
  return (
    <div className={cn('relative overflow-hidden bg-muted', className)}>
      {url && failed !== url ? (
        <Image
          src={url}
          unoptimized={isExternal(url)}
          alt={alt}
          fill
          sizes={sizes}
          priority={priority}
          onError={() => setFailed(url)}
          // Catalogue icons are drawn edge to edge, so they get room around them.
          className={url.includes('/static/master-catalog/') ? 'object-contain p-[20%]' : contain ? 'object-contain' : 'object-cover'}
        />
      ) : (
        <Image src="/img/no-photo.webp" alt="" fill sizes={sizes} className="object-contain" />
      )}
    </div>
  );
}

export function Empty({
  art = 'not_found',
  title,
  text,
  action,
}: {
  art?: 'not_found' | 'orders' | 'saved' | 'inbox' | 'service' | 'dining' | 'buy-and-sell' | 'ads';
  title: string;
  text?: string;
  action?: React.ReactNode;
}) {
  return (
    <div className="flex min-h-[45dvh] flex-col items-center justify-center gap-2 px-6 py-8 text-center">
      <Image src={`/img/app/${art}.webp`} alt="" width={280} height={280} sizes="280px" className="h-auto w-[clamp(200px,32vmin,260px)]" />
      <h2 className="title-section">{title}</h2>
      {text && <p className="max-w-sm text-sm text-muted-foreground">{text}</p>}
      {action && <div className="mt-3">{action}</div>}
    </div>
  );
}

export function ErrorState({ message, retry }: { message: string; retry: () => void }) {
  return (
    <Empty
      title="That didn’t load"
      text={message}
      action={<Button onClick={retry}>Try again</Button>}
    />
  );
}

/** A category as one full picture with its name over it. Sits inside a link or button marked `group`. */
export function CategoryArt({ name, src, sizes, className }: { name: string; src: string | null | undefined; sizes: string; className?: string }) {
  return (
    <span className="relative block">
      <Photo src={src} alt="" sizes={sizes} className={cn('w-full [&_img]:transition-transform [&_img]:duration-300 group-hover:[&_img]:scale-105', className)} />
      <span className="absolute inset-0 flex items-end bg-gradient-to-t from-primary/90 via-transparent via-55% to-transparent p-2 sm:p-3">
        <span className="line-clamp-2 text-left font-semibold leading-tight text-white">{name}</span>
      </span>
    </span>
  );
}

export function CardGrid({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <div className={cn('grid grid-cols-2 gap-3 sm:grid-cols-[repeat(auto-fill,minmax(210px,1fr))] sm:gap-4', className)}>
      {children}
    </div>
  );
}

export function GridSkeleton({ count = 6 }: { count?: number }) {
  return (
    <CardGrid>
      {Array.from({ length: count }, (_, i) => (
        <div key={i} className="surface space-y-2 p-3">
          <Skeleton className="aspect-[4/3] w-full" />
          <Skeleton className="h-4 w-3/4" />
          <Skeleton className="h-3 w-1/2" />
        </div>
      ))}
    </CardGrid>
  );
}

export function Rating({ value, count }: { value: number; count?: number }) {
  if (!value) return <span className="text-xs text-muted-foreground">New</span>;
  return (
    <span className="inline-flex items-center gap-1 text-xs font-medium">
      <Star aria-hidden className="size-3.5 fill-brand text-brand" />
      {value.toFixed(1)}
      {count ? <span className="font-normal text-muted-foreground">({count})</span> : null}
    </span>
  );
}

export function Verified() {
  return (
    <span className="inline-flex items-center gap-1 rounded-md bg-success-bg px-1.5 py-0.5 text-[11px] font-medium text-success">
      <BadgeCheck aria-hidden className="size-3" /> Verified
    </span>
  );
}

export function Price({ minor, mrpMinor, large }: { minor: number; mrpMinor?: number; large?: boolean }) {
  const off = mrpMinor && mrpMinor > minor ? Math.round((1 - minor / mrpMinor) * 100) : 0;
  return (
    <div className="flex flex-wrap items-baseline gap-x-2">
      <span className={cn('font-bold', large ? 'text-3xl text-success' : 'text-base text-foreground')}>{rupees(minor)}</span>
      {off > 0 && (
        <>
          <s className="text-xs text-muted-foreground">{rupees(mrpMinor!)}</s>
          <span className="text-xs font-semibold text-success">{off}% off</span>
        </>
      )}
    </div>
  );
}

export function SectionHeader({ title, href, action = 'See all' }: { title: string; href?: string; action?: string }) {
  return (
    <div className="mb-3 flex items-center justify-between gap-3">
      <h2 className="title-section">{title}</h2>
      {href && (
        <Link href={href} className="shrink-0 text-sm font-medium text-primary hover:underline">
          {action} →
        </Link>
      )}
    </div>
  );
}

export function Chip({ active, ...props }: React.ComponentProps<'button'> & { active?: boolean }) {
  return (
    <button
      type="button"
      aria-pressed={active}
      {...props}
      className={cn(
        'inline-flex h-9 shrink-0 items-center gap-1.5 rounded-full border bg-card px-4 text-sm font-medium transition-colors hover:border-primary/40',
        active && 'border-primary bg-primary text-primary-foreground',
      )}
    />
  );
}

export function QuantityControl({
  line,
  disabled,
  className,
}: {
  line: Omit<CartLine, 'quantity'>;
  disabled?: boolean;
  className?: string;
}) {
  const { quantityOf, set } = useCart();
  const quantity = quantityOf(line.productId);
  if (!quantity) {
    return (
      <Button variant="outline" disabled={disabled} className={cn('h-10', className)} onClick={() => set(line, 1)}>
        <Plus /> {disabled ? 'Unavailable' : 'Add'}
      </Button>
    );
  }
  return (
    <div className={cn('flex h-10 items-center justify-between rounded-md border', className)}>
      <Button variant="ghost" size="icon" aria-label={`Remove one ${line.name}`} onClick={() => set(line, quantity - 1)}>
        <Minus />
      </Button>
      <span aria-live="polite" className="min-w-8 text-center text-sm font-semibold">
        {quantity}
      </span>
      <Button variant="ghost" size="icon" aria-label={`Add one ${line.name}`} onClick={() => set(line, quantity + 1)}>
        <Plus />
      </Button>
    </div>
  );
}

/** Shown wherever a page needs to know where the visitor is. */
export function NeedsLocation() {
  const { detecting, error, detect, setPickerOpen } = useLocation();
  return (
    <div className="surface flex flex-col items-center gap-3 px-6 py-14 text-center">
      <span className="flex size-14 items-center justify-center rounded-full bg-secondary">
        <MapPin className={cn('size-7 text-brand', detecting && 'animate-bounce')} />
      </span>
      <h2 className="title-section">{detecting ? 'Finding you…' : 'Where should we look?'}</h2>
      <p className="max-w-sm text-sm text-muted-foreground">
        {error ?? 'Share your location to see the shops, products and services actually near you.'}
      </p>
      <div className="flex flex-wrap justify-center gap-2">
        <Button onClick={detect} disabled={detecting}>Use my location</Button>
        <Button variant="outline" onClick={() => setPickerOpen(true)}>Search my area</Button>
      </div>
    </div>
  );
}
