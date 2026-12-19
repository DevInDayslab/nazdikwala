import { API_URL } from './format';

export class ApiError extends Error {
  constructor(
    message: string,
    readonly status: number,
  ) {
    super(message);
  }
}

type Tokens = { accessToken: string; refreshToken: string };
const KEY = 'gloxal.tokens';

export const tokens = {
  get(): Tokens | null {
    if (typeof window === 'undefined') return null;
    try {
      return JSON.parse(localStorage.getItem(KEY) ?? 'null');
    } catch {
      return null;
    }
  },
  set(value: Tokens | null) {
    if (value) localStorage.setItem(KEY, JSON.stringify(value));
    else localStorage.removeItem(KEY);
    window.dispatchEvent(new Event('gloxal:auth'));
  },
};

let refreshing: Promise<boolean> | null = null;

async function refresh(): Promise<boolean> {
  const refreshToken = tokens.get()?.refreshToken;
  if (!refreshToken) return false;
  const response = await fetch(`${API_URL}/v1/auth/refresh`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ refreshToken }),
  }).catch(() => null);
  if (!response) return false;
  if (!response.ok) {
    // Only a rejected token signs the person out; a server hiccup does not.
    if (response.status === 401 || response.status === 403) tokens.set(null);
    return false;
  }
  const body = await response.json();
  tokens.set({ accessToken: body.accessToken, refreshToken: body.refreshToken ?? refreshToken });
  return true;
}

export async function api<T>(
  path: string,
  { method = 'GET', body, headers }: { method?: string; body?: unknown; headers?: Record<string, string> } = {},
  retried = false,
): Promise<T> {
  const token = tokens.get()?.accessToken;
  const response = await fetch(`${API_URL}/v1${path}`, {
    method,
    headers: {
      ...(body !== undefined && { 'Content-Type': 'application/json' }),
      ...(token && { Authorization: `Bearer ${token}` }),
      ...headers,
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  }).catch(() => {
    throw new ApiError('Could not reach Gloxal. Check your connection and try again.', 0);
  });
  if (response.status === 401 && token && !retried) {
    refreshing ??= refresh().finally(() => (refreshing = null));
    if (await refreshing) return api<T>(path, { method, body, headers }, true);
  }
  const data = response.status === 204 ? null : await response.json().catch(() => null);
  if (!response.ok) throw new ApiError(data?.message ?? 'Something went wrong. Please try again.', response.status);
  return data as T;
}
