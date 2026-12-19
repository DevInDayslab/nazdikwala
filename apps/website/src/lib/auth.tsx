'use client';

import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import useSWR, { useSWRConfig } from 'swr';
import { api, tokens } from './api';
import type { User } from './types';

type AuthState = {
  user: User | null;
  /** True once we know whether someone is signed in. */
  ready: boolean;
  signedIn: boolean;
  loginOpen: boolean;
  setLoginOpen: (open: boolean) => void;
  /** Run `action` now if signed in, otherwise ask to sign in first. */
  requireAuth: (action?: () => void) => void;
  signIn: (session: { accessToken: string; refreshToken: string; user: User }) => void;
  signOut: () => Promise<void>;
};

const Context = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [signedIn, setSignedIn] = useState<boolean | null>(null);
  const [loginOpen, setOpen] = useState(false);
  const [pending, setPending] = useState<(() => void) | null>(null);
  const { mutate } = useSWRConfig();

  useEffect(() => {
    const sync = () => setSignedIn(Boolean(tokens.get()));
    sync();
    window.addEventListener('gloxal:auth', sync);
    window.addEventListener('storage', sync);
    return () => {
      window.removeEventListener('gloxal:auth', sync);
      window.removeEventListener('storage', sync);
    };
  }, []);

  const { data: user } = useSWR<User>(signedIn ? '/me' : null);

  const setLoginOpen = useCallback((open: boolean) => {
    setOpen(open);
    if (!open) setPending(null);
  }, []);

  const requireAuth = useCallback(
    (action?: () => void) => {
      if (tokens.get()) return action?.();
      setPending(() => action ?? null);
      setOpen(true);
    },
    [],
  );

  const signIn = useCallback<AuthState['signIn']>(
    (session) => {
      tokens.set({ accessToken: session.accessToken, refreshToken: session.refreshToken });
      mutate('/me', session.user, false);
      setOpen(false);
      pending?.();
      setPending(null);
    },
    [mutate, pending],
  );

  const signOut = useCallback(async () => {
    const refreshToken = tokens.get()?.refreshToken;
    await api('/auth/logout', { method: 'POST', body: { refreshToken } }).catch(() => {});
    tokens.set(null);
    // Forget everything fetched for this account.
    await mutate(() => true, undefined, { revalidate: false });
    localStorage.removeItem('gloxal.cache');
  }, [mutate]);

  const value = useMemo(
    () => ({
      user: signedIn ? (user ?? null) : null,
      ready: signedIn !== null,
      signedIn: Boolean(signedIn),
      loginOpen,
      setLoginOpen,
      requireAuth,
      signIn,
      signOut,
    }),
    [signedIn, user, loginOpen, setLoginOpen, requireAuth, signIn, signOut],
  );
  return <Context.Provider value={value}>{children}</Context.Provider>;
}

export function useAuth() {
  const value = useContext(Context);
  if (!value) throw new Error('useAuth needs AuthProvider');
  return value;
}
