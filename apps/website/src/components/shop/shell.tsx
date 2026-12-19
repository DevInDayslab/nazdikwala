'use client';

import Image from 'next/image';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useState } from 'react';
import { ArrowRight, Briefcase, ChevronDown, ClipboardList, Compass, QrCode, Tag, Ticket, UtensilsCrossed, CalendarCheck, Crown, LogOut, Wrench, Heart, Home, LayoutGrid, MapPin, MessageSquare, Search, ShoppingCart, Store, X, User } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuTrigger } from '@/components/ui/dropdown-menu';
import { useAuth } from '@/lib/auth';
import { useCart } from '@/lib/cart';
import { ScannerButton } from './scanner';
import { useLocation } from '@/lib/location';
import { cn } from '@/lib/utils';
import { BackButton } from './back-button';
import { FloatingCards } from './floating-cards';
import { CrownButton } from './premium';
import { GetApp } from './get-app';
import { SiteFooter } from './site-footer';
import LocationDialog from './location-dialog';
import LoginDialog from './login-dialog';

const sections = [
  ['/shops/', 'Shops', Store],
  ['/explore/', 'Explore', Compass],
  ['/find/', 'Quick find', QrCode],
  ['/categories/', 'Categories', LayoutGrid],
  ['/services/', 'Services', Wrench],
  ['/food/', 'Food', UtensilsCrossed],
  ['/buy-sell/', 'Buy & Sell', Tag],
  ['/jobs/', 'Jobs', Briefcase],
  ['/events/', 'Events', Ticket],
] as const;

function SearchBox({ className }: { className?: string }) {
  const router = useRouter();
  const [q, setQ] = useState('');
  return (
    <form
      role="search"
      className={cn(
        'group flex h-12 min-w-0 items-center rounded-full border border-transparent bg-muted transition-[background-color,border-color,box-shadow] focus-within:border-primary focus-within:bg-card focus-within:ring-4 focus-within:ring-primary/10 hover:border-border',
        className,
      )}
      onSubmit={(e) => {
        e.preventDefault();
        if (q.trim()) router.push(`/search/?q=${encodeURIComponent(q.trim())}`);
      }}
    >
      <Search aria-hidden className="ml-4 size-[18px] shrink-0 text-muted-foreground group-focus-within:text-primary" />
      <input
        value={q}
        onChange={(e) => setQ(e.target.value)}
        aria-label="Search for shops, products and services"
        placeholder="Search nearby…"
        enterKeyHint="search"
        className="h-full min-w-0 flex-1 text-ellipsis bg-transparent px-3 text-sm outline-none placeholder:text-muted-foreground"
      />
      {q && (
        <button type="button" aria-label="Clear search" onClick={() => setQ('')} className="mr-1 flex size-8 shrink-0 items-center justify-center rounded-full text-muted-foreground hover:bg-secondary">
          <X className="size-4" />
        </button>
      )}
      <ScannerButton />
      <Button type="submit" aria-label="Search" className="mr-1.5 h-9 min-w-9 rounded-full px-0 lg:px-5">
        <ArrowRight className="lg:hidden" />
        <span className="hidden lg:inline">Search</span>
      </Button>
    </form>
  );
}

function LocationButton({ className }: { className?: string }) {
  const { place, detecting, setPickerOpen } = useLocation();
  return (
    <button
      type="button"
      onClick={() => setPickerOpen(true)}
      className={cn('flex h-12 min-w-0 items-center gap-2.5 rounded-xl pr-2 text-left transition-colors hover:bg-muted', className)}
    >
      <span className="hidden size-10 shrink-0 items-center justify-center rounded-full bg-warning-bg md:flex">
        <MapPin aria-hidden className={cn('size-5 text-brand', detecting && 'animate-bounce')} />
      </span>
      <span className="min-w-0 leading-tight">
        <span className="block text-[11px] text-muted-foreground">Your location</span>
        <span className="flex items-center gap-1 text-sm font-semibold text-primary">
          <span className="truncate">{detecting ? 'Finding you…' : (place?.label ?? 'Set location')}</span>
          <ChevronDown aria-hidden className="size-4 shrink-0" />
        </span>
      </span>
    </button>
  );
}

function CountBadge({ count }: { count: number }) {
  if (!count) return null;
  return (
    <span className="absolute -right-2 -top-2 flex h-4 min-w-4 items-center justify-center rounded-full bg-brand px-1 text-[10px] font-bold text-white">
      {count}
    </span>
  );
}

function HeaderLink({ href, icon: Icon, label, count = 0, phone, wide }: { href: string; icon: typeof Heart; label: string; count?: number; phone?: boolean; wide?: boolean }) {
  return (
    <Link href={href} aria-label={label} className={cn('items-center gap-1.5 text-sm font-medium hover:text-primary', phone ? 'flex' : wide ? 'hidden lg:flex' : 'hidden md:flex')}>
      <span className="relative">
        <Icon className="size-5" />
        <CountBadge count={count} />
      </span>
      <span className="hidden xl:inline">{label}</span>
    </Link>
  );
}

function AccountMenu() {
  const { user, signedIn, ready, requireAuth, signOut } = useAuth();
  if (!ready) return <span className="h-10 w-20" />;
  if (!signedIn) return <Button className="h-10" onClick={() => requireAuth()}>Log in</Button>;
  const name = user?.name?.trim().split(/\s+/)[0] || 'Account';
  return (
    <DropdownMenu>
      <DropdownMenuTrigger className="flex h-10 items-center gap-2 text-sm font-medium" aria-label="Account menu">
        <span className="flex size-8 items-center justify-center rounded-full bg-primary text-white">
          {name.charAt(0).toUpperCase()}
        </span>
        <span className="hidden max-w-28 truncate lg:inline">Hi, {name}</span>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" className="w-48">
        {([['/account/', 'My account', User], ['/orders/', 'My orders', ClipboardList], ['/account/?tab=wishlist', 'Wishlist', Heart], ['/account/?tab=bookings', 'Bookings', CalendarCheck], ['/messages/', 'Messages', MessageSquare], ['/premium/', 'Premium', Crown]] as const).map(([href, text, Icon]) => (
          <DropdownMenuItem key={href} asChild>
            <Link href={href}><Icon aria-hidden />{text}</Link>
          </DropdownMenuItem>
        ))}
        <DropdownMenuItem onSelect={() => signOut()}><LogOut aria-hidden />Log out</DropdownMenuItem>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}

export default function Shell({ children }: { children: React.ReactNode }) {
  const path = usePathname();
  const { count } = useCart();
  const active = (href: string) => (href === '/' ? path === '/' : path.startsWith(href));
  return (
    <div className="flex min-h-dvh flex-col pb-16 md:pb-0">
      <a href="#main" className="sr-only focus:not-sr-only focus:absolute focus:z-50 focus:bg-white focus:p-2">Skip to content</a>
      <header className="sticky top-0 z-30 border-b bg-white">
        <div className="page flex h-16 items-center gap-3 md:h-[72px] lg:gap-5">
          <Link href="/" aria-label="Gloxal home" className="shrink-0">
            <Image src="/img/mark.webp" alt="" width={36} height={36} priority className="md:hidden" />
            <Image src="/img/wordmark.webp" alt="Gloxal" width={107} height={36} priority className="hidden md:block" />
          </Link>
          <span aria-hidden className="h-8 w-px shrink-0 bg-border" />
          <LocationButton className="min-w-0 flex-1 md:min-w-36 md:max-w-48 lg:min-w-44 lg:max-w-56 md:flex-none" />
          <SearchBox className="hidden flex-1 md:flex" />
          <div className="ml-auto flex shrink-0 items-center gap-4 lg:gap-5">
            <CrownButton />
            <HeaderLink wide href="/orders/" icon={ClipboardList} label="Orders" />
            <HeaderLink wide href="/account/?tab=wishlist" icon={Heart} label="Wishlist" />
            <HeaderLink href="/messages/" icon={MessageSquare} label="Messages" phone />
            <HeaderLink href="/cart/" icon={ShoppingCart} label="Cart" count={count} />
            <div className="hidden md:block">
              <AccountMenu />
            </div>
          </div>
        </div>
        <div className="page pb-3 md:hidden">
          <SearchBox />
        </div>
        <nav aria-label="Sections" className="border-t">
          <div className="page no-scrollbar flex gap-6 overflow-x-auto">
            {sections.map(([href, text, Icon]) => (
              <Link
                key={href}
                href={href}
                aria-current={active(href) ? 'page' : undefined}
                className={cn('flex shrink-0 items-center gap-1.5 border-b-2 border-transparent py-2.5 text-sm font-medium text-muted-foreground', active(href) && 'border-brand text-foreground')}
              >
                <Icon aria-hidden className="size-4" />
                {text}
              </Link>
            ))}
          </div>
        </nav>
      </header>

      <main id="main" className="page flex-1 py-4 sm:py-6">
        <BackButton />
        {children}
      </main>

      <footer className="mt-8">
        <div className="page pb-8">
          <GetApp />
        </div>
        <SiteFooter />
      </footer>
      <FloatingCards />

      <nav aria-label="Main" className="fixed inset-x-0 bottom-0 z-30 grid grid-cols-5 border-t bg-white pb-[env(safe-area-inset-bottom)] md:hidden">
        {([['/', 'Home', Home], ['/shops/', 'Shops', Store], ['/categories/', 'Categories', LayoutGrid], ['/cart/', 'Cart', ShoppingCart], ['/account/', 'Account', User]] as const).map(([href, text, Icon]) => (
          <Link key={href} href={href} aria-current={active(href) ? 'page' : undefined} className={cn('flex h-16 flex-col items-center justify-center gap-1 text-[11px] font-medium text-muted-foreground', active(href) && 'text-primary')}>
            <span className="relative">
              <Icon className="size-5" />
              {href === '/cart/' && <CountBadge count={count} />}
            </span>
            {text}
          </Link>
        ))}
      </nav>
      <LoginDialog />
      <LocationDialog />
    </div>
  );
}
