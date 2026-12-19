'use client';

/* A photo taken in the header's scanner, handed to the Quick find page to search with. */
import { useEffect, useEffectEvent } from 'react';

let next: File | null = null;
const listeners = new Set<() => void>();

export function handOff(photo: File) {
  next = photo;
  listeners.forEach((listener) => listener());
}

export function useHandoff(take: (photo: File) => void) {
  const onTake = useEffectEvent(take);
  useEffect(() => {
    const check = () => {
      if (!next) return;
      const photo = next;
      next = null;
      onTake(photo);
    };
    check();
    listeners.add(check);
    return () => {
      listeners.delete(check);
    };
  }, []);
}
