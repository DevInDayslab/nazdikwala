import { accessTokenNeedsRefresh } from "./access-token";
import {
  clearAuthSession,
  getStoredAccessToken,
  getStoredRefreshToken,
  persistAuthSession,
} from "./auth-storage";
import type { ApiError, AuthSession } from "./types";
import {
  API_BASE,
  getApiBase,
  getApiMediaOrigin,
  getConfiguredApiBase,
} from "./api-base";

export {
  API_BASE,
  getApiBase,
  getApiMediaOrigin,
  getConfiguredApiBase,
} from "./api-base";

export function resolveMediaUrl(url: string | null | undefined): string | null {
  if (!url) return null;
  const trimmed = url.trim();
  if (!trimmed) return null;
  if (/^(https?:|blob:|data:)/i.test(trimmed)) return trimmed;
  const origin = getApiMediaOrigin();
  if (trimmed.startsWith("/")) return `${origin}${trimmed}`;
  return `${getApiBase()}/${trimmed}`;
}

type RequestOptions = Omit<RequestInit, "body"> & {
  body?: unknown;
  auth?: boolean;
};

let refreshPromise: Promise<string | null> | null = null;

function parseError(response: Response, body: unknown): ApiError {
  const payload = body as { message?: string; code?: string };
  const message = payload.message ?? response.statusText ?? "Request failed";
  if (response.status === 404 && message.includes("Route POST:")) {
    console.error("[api]", message, { apiBase: getConfiguredApiBase() });
  }
  return {
    statusCode: response.status,
    message,
    code: payload.code,
  };
}

function apiUnreachableMessage(): string {
  const base = getApiBase();
  if (base.startsWith("/")) {
    return "Could not reach the API through the dev proxy. Check that the backend is running and restart `next dev` after changing API env vars.";
  }
  return `Could not reach the API at ${base}.`;
}

async function refreshAccessToken(): Promise<string | null> {
  const refreshToken = getStoredRefreshToken();
  if (!refreshToken) {
    clearAuthSession();
    return null;
  }

  const response = await fetch(`${getApiBase()}/auth/refresh`, {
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

async function readPayload(response: Response): Promise<unknown> {
  const contentType = response.headers.get("content-type");
  if (contentType?.includes("application/json")) {
    return response.json();
  }
  const text = await response.text();
  return text ? text : null;
}

export async function apiRequest<T>(
  path: string,
  options: RequestOptions = {},
): Promise<T> {
  const { body, auth = true, headers, ...rest } = options;
  const requestHeaders = new Headers(headers);
  const apiBase = getApiBase();

  if (body !== undefined && !requestHeaders.has("Content-Type")) {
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

  const encodedBody =
    body === undefined
      ? undefined
      : body instanceof ArrayBuffer || body instanceof Uint8Array
        ? body
        : JSON.stringify(body);

  let response: Response;
  try {
    response = await fetch(`${apiBase}${path}`, {
      ...rest,
      headers: requestHeaders,
      body: encodedBody as BodyInit | undefined,
    });
  } catch {
    throw {
      statusCode: 0,
      message: apiUnreachableMessage(),
    } satisfies ApiError;
  }

  const payload = await readPayload(response);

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
    let retryResponse: Response;
    try {
      retryResponse = await fetch(`${apiBase}${path}`, {
        ...rest,
        headers: requestHeaders,
        body: encodedBody as BodyInit | undefined,
      });
    } catch {
      throw {
        statusCode: 0,
        message: apiUnreachableMessage(),
      } satisfies ApiError;
    }
    const retryPayload = await readPayload(retryResponse);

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

export async function logoutVendor(): Promise<void> {
  const refreshToken = getStoredRefreshToken();
  clearAuthSession();
  if (!refreshToken) return;
  try {
    await fetch(`${getApiBase()}/auth/logout`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refreshToken }),
    });
  } catch {
    // Best-effort server logout. The local session is already cleared.
  }
}

export async function fetchCurrentUser() {
  return apiRequest<AuthSession["user"]>("/me");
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

export function idempotencyKey(prefix: string) {
  return `${prefix}-${Date.now().toString(16)}-${Math.random().toString(16).slice(2)}`;
}
