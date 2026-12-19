'use client';

import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';

export type CartLine = {
  productId: string;
  name: string;
  imageUrl: string | null;
  priceMinor: number;
  mrpMinor: number;
  quantity: number;
  vendorId: string;
  vendorName: string;
};

export type CartGroup = { vendorId: string; vendorName: string; lines: CartLine[]; subtotalMinor: number };

type CartState = {
  lines: CartLine[];
  groups: CartGroup[];
  count: number;
  totalMinor: number;
  ready: boolean;
  quantityOf: (productId: string) => number;
  set: (line: Omit<CartLine, 'quantity'>, quantity: number) => void;
  clearVendor: (vendorId: string) => void;
};

const KEY = 'gloxal.cart';
const Context = createContext<CartState | null>(null);

const read = (): CartLine[] => {
  try {
    return JSON.parse(localStorage.getItem(KEY) ?? '[]');
  } catch {
    return [];
  }
};

/** The cart lives in the browser so it works before sign in; checkout sends one shop's lines to the API. */
export function CartProvider({ children }: { children: React.ReactNode }) {
  const [lines, setLines] = useState<CartLine[]>([]);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    const load = () => {
      setLines(read());
      setReady(true);
    };
    load();
    window.addEventListener('storage', load);
    return () => window.removeEventListener('storage', load);
  }, []);

  const update = useCallback((change: (lines: CartLine[]) => CartLine[]) => {
    const next = change(read());
    localStorage.setItem(KEY, JSON.stringify(next));
    setLines(next);
  }, []);

  const set = useCallback<CartState['set']>(
    (line, quantity) =>
      update((current) => {
        const capped = Math.min(99, Math.max(0, quantity));
        const exists = current.some((l) => l.productId === line.productId);
        if (!exists) return capped ? [...current, { ...line, quantity: capped }] : current;
        return current
          .map((l) => (l.productId === line.productId ? { ...l, ...line, quantity: capped } : l))
          .filter((l) => l.quantity > 0);
      }),
    [update],
  );

  const clearVendor = useCallback(
    (vendorId: string) => update((current) => current.filter((l) => l.vendorId !== vendorId)),
    [update],
  );

  const value = useMemo<CartState>(() => {
    const groups: CartGroup[] = [];
    for (const line of lines) {
      let group = groups.find((g) => g.vendorId === line.vendorId);
      if (!group) groups.push((group = { vendorId: line.vendorId, vendorName: line.vendorName, lines: [], subtotalMinor: 0 }));
      group.lines.push(line);
      group.subtotalMinor += line.priceMinor * line.quantity;
    }
    return {
      lines,
      groups,
      ready,
      count: lines.reduce((sum, l) => sum + l.quantity, 0),
      totalMinor: groups.reduce((sum, g) => sum + g.subtotalMinor, 0),
      quantityOf: (id) => lines.find((l) => l.productId === id)?.quantity ?? 0,
      set,
      clearVendor,
    };
  }, [lines, ready, set, clearVendor]);

  return <Context.Provider value={value}>{children}</Context.Provider>;
}

export function useCart() {
  const value = useContext(Context);
  if (!value) throw new Error('useCart needs CartProvider');
  return value;
}
