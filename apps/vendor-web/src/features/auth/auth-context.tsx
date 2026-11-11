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

import { fetchCurrentUser, getApiErrorMessage, logoutVendor } from "@/lib/api-client";
import {
  clearAuthSession,
  getStoredUser,
  hasStoredSession,
} from "@/lib/auth-storage";
import { fetchMyVendor } from "@/lib/vendor-api";
import { vendorHomeDestination } from "@/lib/vendor-home";
import type { AuthUser, VendorProfile } from "@/lib/types";

type AuthContextValue = {
  user: AuthUser | null;
  vendor: VendorProfile | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  refreshVendor: () => Promise<VendorProfile | null>;
  setVendorProfile: (profile: VendorProfile | null) => void;
  logout: () => Promise<void>;
  setUser: (user: AuthUser | null) => void;
};

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const router = useRouter();
  const [user, setUser] = useState<AuthUser | null>(null);
  const [vendor, setVendor] = useState<VendorProfile | null>(null);
  const [isLoading, setIsLoading] = useState(true);

  const refreshVendor = useCallback(async () => {
    const next = await fetchMyVendor();
    setVendor(next);
    return next;
  }, []);

  const setVendorProfile = useCallback((profile: VendorProfile | null) => {
    setVendor(profile);
  }, []);

  useEffect(() => {
    let active = true;

    void (async () => {
      if (!hasStoredSession()) {
        clearAuthSession();
        if (active) {
          setUser(null);
          setVendor(null);
          setIsLoading(false);
        }
        return;
      }

      const cachedUser = getStoredUser();
      if (cachedUser?.role === "VENDOR" && active) {
        setUser(cachedUser);
      }

      try {
        const currentUser = await fetchCurrentUser();
        if (!active) return;
        if (currentUser.role !== "VENDOR") {
          clearAuthSession();
          setUser(null);
          setVendor(null);
          return;
        }
        setUser(currentUser);
        const nextVendor = await fetchMyVendor();
        if (active) setVendor(nextVendor);
      } catch {
        if (!active) return;
        clearAuthSession();
        setUser(null);
        setVendor(null);
      } finally {
        if (active) setIsLoading(false);
      }
    })();

    return () => {
      active = false;
    };
  }, []);

  const logout = useCallback(async () => {
    await logoutVendor();
    setUser(null);
    setVendor(null);
    router.replace("/login");
  }, [router]);

  const value = useMemo(
    () => ({
      user,
      vendor,
      isLoading,
      isAuthenticated: Boolean(user),
      refreshVendor,
      setVendorProfile,
      logout,
      setUser,
    }),
    [user, vendor, isLoading, refreshVendor, setVendorProfile, logout],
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

export { getApiErrorMessage, vendorHomeDestination };
