export const API_URL = process.env.NEXT_PUBLIC_API_URL ?? 'https://backend-production-55e64.up.railway.app';

/** Absolute address of a photo the API returned, or null when there is none. */
export function mediaUrl(value: string | null | undefined): string | null {
  return value ? new URL(value, API_URL).href : null;
}

/** Photos from other hosts are shown as they are: next/image only resizes the hosts it is told about. */
export const isExternal = (url: string) => !url.startsWith(`${new URL(API_URL).origin}/`);

export const rupees = (minor: number) =>
  `₹${(minor / 100).toLocaleString('en-IN', { maximumFractionDigits: 2 })}`;

export const shortDate = (iso: string) =>
  new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' });

/** `OUT_FOR_DELIVERY` → `Out for delivery`. */
export const label = (value: string) =>
  value.charAt(0) + value.slice(1).toLowerCase().replaceAll('_', ' ');
