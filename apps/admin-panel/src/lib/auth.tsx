"use client";

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from "react";

import { createApiClient } from "./api";
import {
  DEFAULT_ADMIN_PASSWORD,
  DEFAULT_ADMIN_PHONE,
} from "./dev-auth";

const TOKEN_KEY = "nazdikwala_admin_token";
const USER_KEY = "nazdikwala_admin_user";

type AdminUser = {
  id: string;
  name: string | null;
  phone: string;
  role: string;
};

type AuthContextValue = {
  token: string | null;
  user: AdminUser | null;
  api: ReturnType<typeof createApiClient>;
  login: (accessToken: string, phone: string) => Promise<void>;
  loginWithPassword: (phone: string, password: string) => Promise<void>;
  logout: () => void;
  isReady: boolean;
};

const AuthContext = createContext<AuthContextValue | null>(null);

function readStoredUser(): AdminUser | null {
  if (typeof window === "undefined") return null;
  const storedUser = localStorage.getItem(USER_KEY);
  if (!storedUser) return null;
  try {
    return JSON.parse(storedUser) as AdminUser;
  } catch {
    localStorage.removeItem(USER_KEY);
    return null;
  }
}

function persistSession(accessToken: string, user: AdminUser) {
  localStorage.setItem(TOKEN_KEY, accessToken);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [token, setToken] = useState<string | null>(null);
  const [user, setUser] = useState<AdminUser | null>(null);
  const [isReady, setIsReady] = useState(false);

  const applySession = useCallback((accessToken: string, nextUser: AdminUser) => {
    setToken(accessToken);
    setUser(nextUser);
    persistSession(accessToken, nextUser);
  }, []);

  useEffect(() => {
    let cancelled = false;

    void (async () => {
      const storedToken = localStorage.getItem(TOKEN_KEY);
      const storedUser = readStoredUser();
      if (storedToken && storedUser) {
        if (!cancelled) {
          setToken(storedToken);
          setUser(storedUser);
          setIsReady(true);
        }
        return;
      }

      try {
        const client = createApiClient(() => null);
        const result = await client.loginWithPassword(
          DEFAULT_ADMIN_PHONE,
          DEFAULT_ADMIN_PASSWORD,
        );
        if (!cancelled) {
          applySession(result.accessToken, result.user);
        }
      } catch {
        // Session bootstrap failed; pages may show API errors until backend is up.
      } finally {
        if (!cancelled) {
          setIsReady(true);
        }
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [applySession]);

  const getToken = useCallback(() => token, [token]);
  const api = useMemo(() => createApiClient(getToken), [getToken]);

  const login = useCallback(
    async (accessToken: string, phone: string) => {
      const client = createApiClient(() => null);
      const result = await client.login(accessToken, phone);
      applySession(result.accessToken, result.user);
    },
    [applySession],
  );

  const loginWithPassword = useCallback(
    async (phone: string, password: string) => {
      const client = createApiClient(() => null);
      const result = await client.loginWithPassword(phone, password);
      applySession(result.accessToken, result.user);
    },
    [applySession],
  );

  const logout = useCallback(() => {
    setToken(null);
    setUser(null);
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
  }, []);

  const value = useMemo(
    () => ({ token, user, api, login, loginWithPassword, logout, isReady }),
    [token, user, api, login, loginWithPassword, logout, isReady],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error("useAuth must be used within AuthProvider");
  }
  return context;
}
