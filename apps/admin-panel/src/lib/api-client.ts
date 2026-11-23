import { accessTokenNeedsRefresh } from "./access-token";
import {
  clearAuthSession,
  getStoredAccessToken,
  getStoredRefreshToken,
  persistAuthSession,
} from "./auth-storage";
import type { ApiError, AuthSession } from "./types";

export const API_BASE =
  process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8080/v1";

export function resolveMediaUrl(url: string | null | undefined): string | null {
  if (!url) return null;
  const trimmed = url.trim();
  if (!trimmed) return null;
  if (/^https?:\/\//i.test(trimmed)) return trimmed;
  const origin = API_BASE.replace(/\/v1\/?$/, "");
  if (trimmed.startsWith("/")) return `${origin}${trimmed}`;
  return `${API_BASE}/${trimmed}`;
}

type RequestOptions = Omit<RequestInit, "body"> & {
  body?: unknown;
  auth?: boolean;
};

let refreshPromise: Promise<string | null> | null = null;

function parseError(response: Response, body: unknown): ApiError {
  const payload = body as { message?: string };
  return {
    statusCode: response.status,
    message: payload.message ?? response.statusText ?? "Request failed",
  };
}

async function refreshAccessToken(): Promise<string | null> {
  const refreshToken = getStoredRefreshToken();
  if (!refreshToken) {
    clearAuthSession();
    return null;
  }

  const response = await fetch(`${API_BASE}/auth/refresh`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ refreshToken }),
  });

  if (!response.ok) {
    clearAuthSession();
    return null;
  }

  const session = (await response.json()) as AuthSession;
  persistAuthSession(session);
  return session.accessToken;
}

async function getValidAccessToken(): Promise<string | null> {
  const accessToken = getStoredAccessToken();
  if (!accessToken) {
    return null;
  }
  if (!accessTokenNeedsRefresh(accessToken)) {
    return accessToken;
  }
  return refreshAccessToken();
}

export async function apiRequest<T>(
  path: string,
  options: RequestOptions = {},
): Promise<T> {
  const { body, auth = true, headers, ...rest } = options;
  const requestHeaders = new Headers(headers);

  if (body !== undefined) {
    requestHeaders.set("Content-Type", "application/json");
  }

  if (auth) {
    const accessToken = await getValidAccessToken();
    if (!accessToken) {
      clearAuthSession();
      throw {
        statusCode: 401,
        message: "Session expired. Please sign in again.",
      } satisfies ApiError;
    }
    requestHeaders.set("Authorization", `Bearer ${accessToken}`);
  }

  const response = await fetch(`${API_BASE}${path}`, {
    ...rest,
    headers: requestHeaders,
    body: body === undefined ? undefined : JSON.stringify(body),
  });

  let payload: unknown = null;
  const contentType = response.headers.get("content-type");
  if (contentType?.includes("application/json")) {
    payload = await response.json();
  }

  if (response.status === 401 && auth) {
    if (!refreshPromise) {
      refreshPromise = refreshAccessToken().finally(() => {
        refreshPromise = null;
      });
    }

    const nextAccessToken = await refreshPromise;
    if (!nextAccessToken) {
      throw {
        statusCode: 401,
        message: "Session expired. Please sign in again.",
      } satisfies ApiError;
    }

    requestHeaders.set("Authorization", `Bearer ${nextAccessToken}`);
    const retryResponse = await fetch(`${API_BASE}${path}`, {
      ...rest,
      headers: requestHeaders,
      body: body === undefined ? undefined : JSON.stringify(body),
    });

    let retryPayload: unknown = null;
    const retryContentType = retryResponse.headers.get("content-type");
    if (retryContentType?.includes("application/json")) {
      retryPayload = await retryResponse.json();
    }

    if (!retryResponse.ok) {
      if (retryResponse.status === 401) {
        clearAuthSession();
      }
      throw parseError(retryResponse, retryPayload);
    }

    return retryPayload as T;
  }

  if (!response.ok) {
    if (response.status === 401) {
      clearAuthSession();
    }
    throw parseError(response, payload);
  }

  return payload as T;
}

export async function loginAdmin(
  identifier: string,
  password: string,
): Promise<AuthSession> {
  const response = await fetch(`${API_BASE}/admin/auth/login`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ identifier, password }),
  });

  const payload = await response.json();
  if (!response.ok) {
    throw parseError(response, payload);
  }

  const session = payload as AuthSession;
  if (session.user.role !== "ADMIN") {
    throw {
      statusCode: 403,
      message: "This account does not have admin access.",
    } satisfies ApiError;
  }

  persistAuthSession(session);
  return session;
}

export async function logoutAdmin(): Promise<void> {
  const refreshToken = getStoredRefreshToken();
  if (refreshToken) {
    try {
      await fetch(`${API_BASE}/auth/logout`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ refreshToken }),
      });
    } catch {
      // Best-effort logout; local session is always cleared.
    }
  }
  clearAuthSession();
}

export async function fetchCurrentUser() {
  return apiRequest<AuthSession["user"]>("/me");
}
