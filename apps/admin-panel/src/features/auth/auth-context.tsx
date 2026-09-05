"use client";

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import { useRouter } from "next/navigation";

import {
  fetchCurrentUser,
  loginAdmin,
  logoutAdmin,
} from "@/lib/api-client";
import {
  clearAuthSession,
  getStoredUser,
  hasStoredSession,
} from "@/lib/auth-storage";
import type { ApiError, AuthSession, AuthUser } from "@/lib/types";

type AuthContextValue = {
  user: AuthUser | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  login: (identifier: string, password: string, redirectTo?: string) => Promise<void>;
  logout: () => Promise<void>;
};

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const router = useRouter();
  const [user, setUser] = useState<AuthUser | null>(null);
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    let active = true;

    void (async () => {
      if (!hasStoredSession()) {
        if (active) {
          setUser(null);
          setIsLoading(false);
        }
        return;
      }

      const cachedUser = getStoredUser();
      if (cachedUser?.role === "ADMIN" && active) {
        setUser(cachedUser);
      }

      try {
        const currentUser = await fetchCurrentUser();
        if (!active) return;
        if (currentUser.role !== "ADMIN") {
          clearAuthSession();
          setUser(null);
          return;
        }
        setUser(currentUser);
      } catch {
        if (!active) return;
        clearAuthSession();
        setUser(null);
      } finally {
        if (active) {
          setIsLoading(false);
        }
      }
    })();

    return () => {
      active = false;
    };
  }, []);

  const login = useCallback(
    async (identifier: string, password: string, redirectTo = "/admin") => {
      const session: AuthSession = await loginAdmin(identifier, password);
      setUser(session.user);
      router.replace(redirectTo);
    },
    [router],
  );

  const logout = useCallback(async () => {
    await logoutAdmin();
    setUser(null);
    router.replace("/admin/login");
  }, [router]);

  const value = useMemo(
    () => ({
      user,
      isLoading,
      isAuthenticated: Boolean(user),
      login,
      logout,
    }),
    [user, isLoading, login, logout],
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

export function getApiErrorMessage(error: unknown) {
  if (
    typeof error === "object" &&
    error !== null &&
    "message" in error &&
    typeof (error as ApiError).message === "string"
  ) {
    return (error as ApiError).message;
  }
  if (error instanceof Error) {
    return error.message;
  }
  return "Something went wrong. Please try again.";
}
