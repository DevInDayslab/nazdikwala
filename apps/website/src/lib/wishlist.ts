'use client';

/* Saved products. The app keeps these on the device, so the web does too. */
import { useSyncExternalStore } from 'react';

export type SavedProduct = { kind?: 'product' | 'event'; id: string; name: string; imageUrl: string | null; priceMinor: number };

const KEY = 'gloxal.wishlist';
const EMPTY: SavedProduct[] = [];
const listeners = new Set<() => void>();
let cache: { raw: string | null; list: SavedProduct[] } = { raw: null, list: EMPTY };

function read() {
  const raw = localStorage.getItem(KEY);
  if (raw !== cache.raw) {
    try {
      cache = { raw, list: JSON.parse(raw ?? '[]') };
    } catch {
      cache = { raw, list: EMPTY };
    }
  }
  return cache.list;
}
const subscribe = (listener: () => void) => {
  listeners.add(listener);
  return () => listeners.delete(listener);
};

export function toggleSaved({ id, name, imageUrl, priceMinor, kind }: SavedProduct) {
  const list = read();
  const next = list.some((p) => p.id === id) ? list.filter((p) => p.id !== id) : [{ id, name, imageUrl, priceMinor, kind }, ...list];
  localStorage.setItem(KEY, JSON.stringify(next));
  listeners.forEach((listener) => listener());
}

export const useWishlist = () => useSyncExternalStore(subscribe, read, () => EMPTY);
