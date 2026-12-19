'use client';

import { useEffect } from 'react';
import { SWRConfig, type Cache } from 'swr';
import { api } from '@/lib/api';
import { AuthProvider } from '@/lib/auth';
import { CartProvider } from '@/lib/cart';
import { LocationProvider } from '@/lib/location';
import { Toaster } from '@/components/ui/sonner';

const CACHE_KEY = 'gloxal.cache';
// Only lists for a place are kept between visits. Everything else is server rendered or private,
// and restoring those could change the page while React is still hydrating it.
const KEPT = /^\/(discovery|feed|search|listings|jobs)\?.*lat=/;
const cache: Cache = new Map();

/** Shows the last visit's shops and products at once, while SWR refreshes them. */
function useStoredCache() {
  useEffect(() => {
    try {
      const entries: [string, unknown][] = JSON.parse(localStorage.getItem(CACHE_KEY) ?? '[]');
      for (const [key, data] of entries) if (cache.get(key)?.data === undefined) cache.set(key, { data });
    } catch {}
    const save = () => {
      const entries = [...(cache.keys() as IterableIterator<string>)]
        .filter((key) => KEPT.test(key) && cache.get(key)?.data !== undefined)
        .slice(-40)
        .map((key) => [key, cache.get(key)!.data]);
      try {
        localStorage.setItem(CACHE_KEY, JSON.stringify(entries));
      } catch {}
    };
    window.addEventListener('pagehide', save);
    return () => window.removeEventListener('pagehide', save);
  }, []);
}

export default function Providers({ children, fallback }: { children: React.ReactNode; fallback: Record<string, unknown> }) {
  useStoredCache();
  return (
    <SWRConfig
      value={{
        provider: () => cache,
        fallback,
        fetcher: (path: string) => api(path),
        // Coming back to the tab picks up changes made in the apps or by shops.
        revalidateOnFocus: true,
        focusThrottleInterval: 30_000,
        dedupingInterval: 30_000,
        keepPreviousData: true,
        errorRetryCount: 2,
      }}
    >
      <AuthProvider>
        <LocationProvider>
          <CartProvider>{children}</CartProvider>
        </LocationProvider>
      </AuthProvider>
      <Toaster position="top-center" />
    </SWRConfig>
  );
}
