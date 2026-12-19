'use client';

import Image from 'next/image';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useState } from 'react';
import { Briefcase, ChevronDown, ClipboardList, Compass, QrCode, Tag, Ticket, UtensilsCrossed, Wrench, Heart, Home, LayoutGrid, MapPin, MessageSquare, Search, ShoppingCart, Store, User } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuTrigger } from '@/components/ui/dropdown-menu';
import { useAuth } from '@/lib/auth';
import { useCart } from '@/lib/cart';
import { useLocation } from '@/lib/location';
import { cn } from '@/lib/utils';
import { GetApp } from './get-app';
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
      className={cn('flex h-11 items-center rounded-lg border bg-card focus-within:border-primary', className)}
      onSubmit={(e) => {
        e.preventDefault();
        if (q.trim()) router.push(`/search/?q=${encodeURIComponent(q.trim())}`);
      }}
    >
      <Search aria-hidden className="ml-3 size-4 shrink-0 text-muted-foreground" />
      <input
        value={q}
        onChange={(e) => setQ(e.target.value)}
        aria-label="Search for shops, products and services"
        placeholder="Search shops, products, services…"
        className="h-full min-w-0 flex-1 bg-transparent px-2 text-sm outline-none"
      />
      <Button type="submit" className="mr-1 h-9">Search</Button>
    </form>
  );
}

function LocationButton({ className }: { className?: string }) {
  const { place, detecting, setPickerOpen } = useLocation();
  return (
    <button
      type="button"
      onClick={() => setPickerOpen(true)}
      className={cn('flex h-11 min-w-0 items-center gap-1.5 rounded-lg border bg-card px-3 text-sm font-medium', className)}
    >
      <MapPin aria-hidden className="size-4 shrink-0 text-brand" />
      <span className="truncate">{detecting ? 'Finding you…' : (place?.label ?? 'Set location')}</span>
      <ChevronDown aria-hidden className="size-4 shrink-0 text-muted-foreground" />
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

function HeaderLink({ href, icon: Icon, label, count = 0 }: { href: string; icon: typeof Heart; label: string; count?: number }) {
  return (
    <Link href={href} className="hidden items-center gap-1.5 text-sm font-medium hover:text-primary md:flex">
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
  const name = user?.name?.split(' ')[0] || 'Account';
  return (
    <DropdownMenu>
      <DropdownMenuTrigger className="flex h-10 items-center gap-2 text-sm font-medium" aria-label="Account menu">
        <span className="flex size-8 items-center justify-center rounded-full bg-primary text-white">
          {name.charAt(0).toUpperCase()}
        </span>
        <span className="hidden max-w-28 truncate lg:inline">Hi, {name}</span>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" className="w-44">
        {[['/account/', 'My account'], ['/orders/', 'My orders'], ['/account/?tab=wishlist', 'Wishlist'], ['/account/?tab=bookings', 'Bookings'], ['/messages/', 'Messages'], ['/premium/', 'Premium']].map(([href, text]) => (
          <DropdownMenuItem key={href} asChild>
            <Link href={href}>{text}</Link>
          </DropdownMenuItem>
        ))}
        <DropdownMenuItem onSelect={() => signOut()}>Log out</DropdownMenuItem>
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
        <div className="page flex h-16 items-center gap-3 lg:gap-5">
          <Link href="/" aria-label="Gloxal home" className="shrink-0">
            <Image src="/img/wordmark.webp" alt="Gloxal" width={107} height={36} priority />
          </Link>
          <LocationButton className="max-w-[45%] shrink md:max-w-52" />
          <SearchBox className="hidden flex-1 md:flex" />
          <div className="ml-auto flex shrink-0 items-center gap-4 lg:gap-5">
            <HeaderLink href="/orders/" icon={ClipboardList} label="Orders" />
            <HeaderLink href="/account/?tab=wishlist" icon={Heart} label="Wishlist" />
            <HeaderLink href="/messages/" icon={MessageSquare} label="Messages" />
            <HeaderLink href="/cart/" icon={ShoppingCart} label="Cart" count={count} />
            <AccountMenu />
          </div>
        </div>
        <div className="page pb-2.5 md:hidden">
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

      <main id="main" className="page flex-1 py-4 sm:py-6">{children}</main>

      <footer className="mt-8 border-t bg-white">
        <div className="page space-y-6 py-6">
          <GetApp />
          <div className="flex flex-wrap items-center justify-between gap-3 text-sm text-muted-foreground">
            <nav aria-label="Footer" className="flex flex-wrap gap-x-5 gap-y-2">
              {[['/welcome/', 'About Gloxal'], ['/sell-on-gloxal/', 'Sell on Gloxal'], ['/help/', 'Help'], ['/contact/', 'Contact'], ['/privacy-policy/', 'Privacy'], ['/terms-and-conditions/', 'Terms'], ['/refund-policy/', 'Refunds']].map(([href, text]) => (
                <a key={href} href={href} className="hover:text-foreground">{text}</a>
              ))}
            </nav>
            <p>© {new Date().getFullYear()} Gloxal</p>
          </div>
        </div>
      </footer>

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
