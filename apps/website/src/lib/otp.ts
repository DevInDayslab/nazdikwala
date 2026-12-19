/* Phone sign in. Live uses MSG91's web widget, the same service as the app; a local API takes its own OTP. */
import { api } from './api';
import type { User } from './types';

export type Session = { accessToken: string; refreshToken: string; user: User };

const widgetId = process.env.NEXT_PUBLIC_MSG91_WEB_WIDGET_ID;
const tokenAuth = process.env.NEXT_PUBLIC_MSG91_WEB_WIDGET_AUTH_TOKEN;
export const usesMsg91 = Boolean(widgetId && tokenAuth);
export const CAPTCHA_ID = 'msg91-captcha';

/* Same flow as apps/vendor-web/src/lib/msg91-otp-service.ts: security check first, then a request ID carried through resend and verify. */
type Callback = (result: unknown) => void;
declare global {
  interface Window {
    initSendOTP?: (config: Record<string, unknown>) => void;
    sendOtp?: (identifier: string, ok: Callback, fail: Callback) => void;
    verifyOtp?: (otp: string, ok: Callback, fail: Callback, reqId?: string) => void;
    retryOtp?: (channel: string | null, ok: Callback, fail: Callback, reqId?: string) => void;
    isCaptchaVerified?: () => boolean;
  }
}

const SCRIPTS = ['https://verify.msg91.com/otp-provider.js', 'https://verify.phone91.com/otp-provider.js'];
let script: Promise<void> | null = null;
let widget: Promise<void> | null = null;
let startedFor: HTMLElement | null = null;
let reqId = '';

export function loadScript(src: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const tag = document.createElement('script');
    tag.src = src;
    tag.async = true;
    tag.onload = () => resolve();
    tag.onerror = () => {
      tag.remove();
      reject(new Error('Could not load sign in. Check your connection.'));
    };
    document.head.appendChild(tag);
  });
}

const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Starts the widget so its security check is on screen before "Send code". */
export function prepare(): Promise<void> {
  if (!usesMsg91) return Promise.resolve();
  // A reopened dialog has a new box for the security check, so start again. Never twice for one box:
  // the check takes a moment to appear and a second start fails with "only one captcha per container".
  const box = document.getElementById(CAPTCHA_ID);
  if (box !== startedFor) widget = null;
  startedFor = box;
  widget ??= (async () => {
    script ??= loadScript(SCRIPTS[0]).catch(() => loadScript(SCRIPTS[1]));
    await script.catch((e) => {
      script = null;
      throw e;
    });
    delete window.sendOtp;
    window.initSendOTP?.({ widgetId, tokenAuth, exposeMethods: true, captchaRenderId: CAPTCHA_ID, success: () => {}, failure: () => {} });
    for (let i = 0; i < 50 && !window.sendOtp; i++) await wait(100);
    if (!window.sendOtp) throw new Error('Could not start sign in. Please try again.');
  })().catch((error) => {
    widget = null;
    throw error;
  });
  return widget;
}

const record = (data: unknown) => (data && typeof data === 'object' ? (data as Record<string, unknown>) : {});

/** MSG91 answers in several shapes; take the first field that is filled in. */
function pick(data: unknown, keys: string[]): string {
  if (typeof data === 'string') return data.trim();
  for (const key of keys) {
    const value = record(data)[key];
    if (typeof value === 'string' && value.trim()) return value.trim();
  }
  return '';
}

const call = (run: (ok: Callback, fail: Callback) => void) =>
  new Promise<unknown>((resolve, reject) =>
    run(resolve, (e) => reject(new Error(pick(e, ['message']) || 'That did not work. Please try again.'))),
  );

function requireCaptcha() {
  if (window.isCaptchaVerified && !window.isCaptchaVerified()) {
    const local = ['localhost', '127.0.0.1'].includes(location.hostname);
    throw new Error(local ? 'Complete the security check first. If none appears, it may be blocked on localhost.' : 'Complete the security check first.');
  }
}

const REQ_KEYS = ['reqId', 'req_id', 'requestId', 'message'];

export async function sendCode(phone: string) {
  if (!usesMsg91) {
    await api('/auth/otp/request', { method: 'POST', body: { phone } });
    return;
  }
  await prepare();
  requireCaptcha();
  reqId = pick(await call((ok, fail) => window.sendOtp!(`91${phone}`, ok, fail)), REQ_KEYS);
}

export async function resendCode(phone: string) {
  if (!usesMsg91) return sendCode(phone);
  requireCaptcha();
  reqId = pick(await call((ok, fail) => window.retryOtp!(null, ok, fail, reqId)), REQ_KEYS) || reqId;
}

export async function verifyCode(phone: string, otp: string): Promise<Session> {
  if (!usesMsg91) return api('/auth/otp/verify', { method: 'POST', body: { phone, otp } });
  const result = await call((ok, fail) => window.verifyOtp!(otp, ok, fail, reqId));
  const token = pick(result, ['access-token', 'access_token', 'accessToken', 'token', 'message']);
  if (token.split('.').length < 3) throw new Error('Sign in did not complete. Please try again.');
  return api('/auth/login', { method: 'POST', body: { phone, access_token: token } });
}
