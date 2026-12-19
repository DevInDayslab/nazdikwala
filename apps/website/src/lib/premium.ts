'use client';

/* What the free plan allows, as in the app (discovery_radius.dart). */
import { useSyncExternalStore } from 'react';
import useSWR from 'swr';
import { useAuth } from './auth';

export const FREE_RADIUS_METERS = 1000;
export const FREE_SHOP_LIMIT = 10;
export const FREE_SAVE_LIMIT = 10;
export const RADIUS_OPTIONS = [5000, 10000, 15000, 25000, 50000];
const DEFAULT_RADIUS = 25000;
const KEY = 'gloxal.premium-radius';
const listeners = new Set<() => void>();

const storedRadius = () => {
  const value = Number(localStorage.getItem(KEY));
  return RADIUS_OPTIONS.includes(value) ? value : DEFAULT_RADIUS;
};
const subscribe = (listener: () => void) => {
  listeners.add(listener);
  return () => listeners.delete(listener);
};

export function setRadius(meters: number) {
  localStorage.setItem(KEY, String(meters));
  listeners.forEach((listener) => listener());
}

export function usePremium() {
  const { signedIn, ready } = useAuth();
  const { data, error } = useSWR<{ isPremium: boolean }>(signedIn ? '/me/subscription' : null);
  const chosen = useSyncExternalStore(subscribe, storedRadius, () => DEFAULT_RADIUS);
  const isPremium = Boolean(signedIn && data?.isPremium);
  return {
    isPremium,
    // Lists wait for this, so they are not fetched once as free and again as Premium.
    ready: ready && (!signedIn || Boolean(data || error)),
    radius: isPremium ? chosen : FREE_RADIUS_METERS,
  };
}
