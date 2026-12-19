'use client';

import { Bell, ChevronRight, MessageSquare, PackageCheck, Smartphone } from 'lucide-react';
import Image from 'next/image';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/button';
import { appLinks } from '@/app/(marketing)/app-links';
import { AppleMark, PlayMark } from '@/components/shop/store-marks';

const PERKS = [
  [PackageCheck, 'Live tracking'],
  [Bell, 'Order alerts'],
  [MessageSquare, 'Chat with shops'],
] as const;

/** A code for this very page, so a visitor at a computer can carry on from their phone. */
function PhoneCode() {
  const pathname = usePathname();
  const [code, setCode] = useState('');
  useEffect(() => {
    import('qrcode').then(({ default: QR }) => // The released app opens /shops/ links but has no screen for the list, so that
    // page's code leads to the home page instead.
    QR.toDataURL(pathname === '/shops/' ? `${window.location.origin}/` : window.location.href, { margin: 1, width: 320 }).then(setCode));
  }, [pathname]);
  return (
    <div className="hidden shrink-0 flex-col items-center gap-1 md:flex">
      <div className="size-24 rounded-lg bg-white p-1.5 shadow-lg">
        {code && <img src={code} alt="QR code for this page" className="size-full" />}
      </div>
      <p className="text-[11px] text-white/70">Scan to open this page</p>
    </div>
  );
}

/** What the app adds, with store buttons once the listings are live. */
export function GetApp({ className }: { className?: string }) {
  const stores = [
    { name: 'Google Play', url: appLinks.customer.android, Mark: PlayMark },
    { name: 'App Store', url: appLinks.customer.ios, Mark: AppleMark },
  ];
  const live = stores.some((s) => s.url);
  return (
    <div className={className}>
      <div className="relative flex items-center justify-between gap-5 overflow-hidden rounded-2xl bg-gradient-to-br from-primary via-[#1d2570] to-[#4a2f86] p-4 text-primary-foreground sm:px-6 sm:py-5">
        <span aria-hidden className="pointer-events-none absolute -top-24 right-24 size-64 rounded-full bg-brand/30 blur-3xl" />
        <div className="relative min-w-0 flex-1 space-y-3">
          <div className="flex items-center justify-between gap-3">
            <p className="flex items-center gap-2 text-base font-semibold sm:text-lg">
              <span className="flex size-8 shrink-0 items-center justify-center rounded-lg bg-white">
                <Image src="/img/mark.webp" alt="" width={22} height={22} />
              </span>
              Get Gloxal on your phone
            </p>
            {!live && (
              <Link href="/get-started/" className="flex shrink-0 items-center text-xs font-semibold text-white/80 hover:text-white md:hidden">
                About <ChevronRight aria-hidden className="size-4" />
              </Link>
            )}
          </div>
          <ul className="grid grid-cols-3 gap-2 text-center text-[11px] leading-tight text-white/90 sm:flex sm:flex-wrap sm:gap-x-4 sm:text-sm">
            {PERKS.map(([Icon, text]) => (
              <li key={text} className="flex flex-col items-center gap-1.5 rounded-xl bg-white/10 px-1 py-2.5 sm:flex-row sm:rounded-none sm:bg-transparent sm:p-0">
                <Icon aria-hidden className="size-4 text-brand sm:size-3.5" />
                {text}
              </li>
            ))}
          </ul>
          <div className="grid grid-cols-2 items-center gap-2 text-center text-xs sm:flex sm:flex-wrap">
            {stores.map(({ name, url, Mark }) =>
              url ? (
                <Button key={name} asChild variant="secondary" size="sm">
                  <a href={url} className="[&_svg]:size-4">
                    <Mark />
                    {name}
                  </a>
                </Button>
              ) : (
                <span key={name} className="flex h-8 items-center justify-center gap-1.5 rounded-md border border-white/20 bg-white/10 px-3 [&_svg]:size-4">
                  <Mark />
                  <span className="font-semibold">{name}</span> <span className="text-white/70">soon</span>
                </span>
              ),
            )}
            {!live && (
              <Link href="/get-started/" className="hidden px-1 py-1.5 font-semibold underline underline-offset-4 md:block">
                About the app
              </Link>
            )}
          </div>
        </div>
        <div className="relative hidden md:block">
          <PhoneCode />
        </div>
      </div>
    </div>
  );
}

/** Shared links land on web pages; this hands the same link to the installed app. */
export function OpenInApp({ path }: { path: string }) {
  return (
    <a href={`gloxal://www.gloxal.com${path}`} className="inline-flex h-10 items-center gap-2 rounded-md border bg-card px-4 text-sm font-medium md:hidden">
      <Smartphone className="size-4" /> Open in app
    </a>
  );
}
