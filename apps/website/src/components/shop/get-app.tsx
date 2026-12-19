'use client';

import { Smartphone } from 'lucide-react';
import Link from 'next/link';
import { Button } from '@/components/ui/button';
import { appLinks } from '@/app/(marketing)/app-links';

/** Store buttons once the listings are live; until then the download page. */
export function GetApp({ className }: { className?: string }) {
  const stores = [
    ['Google Play', appLinks.customer.android],
    ['App Store', appLinks.customer.ios],
  ].filter(([, url]) => url);
  return (
    <div className={className}>
      <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl bg-primary p-5 text-primary-foreground">
        <div className="flex items-center gap-3">
          <Smartphone className="size-8 text-brand" />
          <div>
            <p className="font-semibold">Gloxal on your phone</p>
            <p className="text-sm text-white/70">{stores.length ? 'Live order tracking and alerts in the app.' : 'Coming soon to Google Play and the App Store.'}</p>
          </div>
        </div>
        <div className="flex gap-2">
          {stores.length ? (
            stores.map(([name, url]) => (
              <Button key={name} asChild variant="secondary">
                <a href={url}>{name}</a>
              </Button>
            ))
          ) : (
            <Button asChild variant="secondary">
              <Link href="/get-started/">Get the app</Link>
            </Button>
          )}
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
