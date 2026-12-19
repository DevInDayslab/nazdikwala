'use client';

import useSWR from 'swr';
import { useLocation, type Place } from './location';
import { FREE_SHOP_LIMIT, usePremium } from './premium';

// The lists the plan limits apply to, as in the app.
const PLAN_PATHS = ['/discovery', '/feed', '/search', '/posts'];

export const RADIUS_METERS = 10_000;

/** SWR for an endpoint that depends on where the visitor is. Waits for a location. */
export function useNear<T>(path: string | null, params: Record<string, string | number | boolean | undefined> = {}) {
  const { place, ready } = useLocation();
  const plan = usePremium();
  const limited = path !== null && PLAN_PATHS.includes(path);
  const radius = limited ? plan.radius : RADIUS_METERS;
  let key: string | null = null;
  if (path && place && (!limited || plan.ready)) {
    const query = new URLSearchParams({ lat: place.lat.toFixed(4), lng: place.lng.toFixed(4), radiusMeters: String(radius) });
    if (path === '/discovery' && !plan.isPremium) params = { ...params, limit: Math.min(Number(params.limit ?? FREE_SHOP_LIMIT), FREE_SHOP_LIMIT) };
    for (const [name, value] of Object.entries(params)) if (value !== undefined && value !== '') query.set(name, String(value));
    key = `${path}?${query}`;
  }
  return { ...useSWR<T>(key), place, located: ready && (!limited || plan.ready), radius };
}

export function distanceLabel(place: Place | null, lat: number | null, lng: number | null) {
  if (!place || lat == null || lng == null) return undefined;
  const rad = Math.PI / 180;
  const a =
    Math.sin(((lat - place.lat) * rad) / 2) ** 2 +
    Math.cos(place.lat * rad) * Math.cos(lat * rad) * Math.sin(((lng - place.lng) * rad) / 2) ** 2;
  const metres = 12_742_000 * Math.asin(Math.sqrt(a));
  return metres < 1000 ? `${Math.round(metres / 10) * 10} m` : `${(metres / 1000).toFixed(1)} km`;
}
