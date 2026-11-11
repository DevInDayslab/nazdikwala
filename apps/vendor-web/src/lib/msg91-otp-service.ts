"use client";

import {
  isMsg91WebConfigured,
  msg91WebWidgetAuthToken,
  msg91WebWidgetId,
  VENDOR_OTP_LENGTH,
} from "./msg91-config";

export { VENDOR_OTP_LENGTH, isMsg91WebConfigured };

/** DOM mount for MSG91 hCaptcha when exposeMethods + captcha are enabled. */
export const MSG91_CAPTCHA_ELEMENT_ID = "nazdikwala-vendor-msg91-captcha";

const MSG91_SCRIPT_URLS = [
  "https://verify.msg91.com/otp-provider.js",
  "https://verify.phone91.com/otp-provider.js",
] as const;

export const MSG91_CAPTCHA_ERROR_EVENT = "msg91:captcha-error";

let captchaConsoleBridgeInstalled = false;
let captchaBridgeDepth = 0;
let lastBridgedCaptchaErrorAt = 0;

/** MSG91 logs hCaptcha failures to console; bridge into our UI event. */
function installCaptchaConsoleBridge() {
  if (captchaConsoleBridgeInstalled || typeof window === "undefined") return;
  captchaConsoleBridgeInstalled = true;
  const original = console.error.bind(console);
  console.error = (...args: unknown[]) => {
    if (captchaBridgeDepth === 0) {
      const joined = args.map(String).join(" ");
      const looksLikeHcaptchaNetworkError =
        /captchamanager/i.test(joined) &&
        /network-error/i.test(joined);
      if (looksLikeHcaptchaNetworkError) {
        const now = Date.now();
        if (now - lastBridgedCaptchaErrorAt > 1500) {
          lastBridgedCaptchaErrorAt = now;
          captchaBridgeDepth += 1;
          try {
            notifyCaptchaFailure(
              isMsg91LocalhostHost()
                ? "MSG91_CAPTCHA_LOCALHOST"
                : "network-error",
            );
          } finally {
            captchaBridgeDepth -= 1;
          }
        }
        return;
      }
    }
    original(...args);
  };
}

export function isMsg91LocalhostHost(): boolean {
  if (typeof window === "undefined") return false;
  const host = window.location.hostname;
  return host === "localhost" || host === "127.0.0.1";
}

/** hCaptcha (via MSG91) often rejects localhost — use LAN IP or a deployed URL. */
export function msg91LocalDevCaptchaNotice(): string | null {
  if (!isMsg91LocalhostHost()) return null;
  const port = window.location.port;
  const portSuffix = port ? `:${port}` : "";
  return `The security check may not work on localhost. Try http://${window.location.hostname === "localhost" ? "<your-lan-ip>" : "localhost"}${portSuffix}/login or your staging URL instead, and allow hcaptcha.com in any ad blocker.`;
}

type Msg91Window = Window & {
  initSendOTP?: (configuration: Record<string, unknown>) => void;
  sendOtp?: (
    identifier: string,
    onSuccess?: (data: unknown) => void,
    onFailure?: (error: unknown) => void,
  ) => void;
  verifyOtp?: (
    otp: string | number,
    onSuccess?: (data: unknown) => void,
    onFailure?: (error: unknown) => void,
    reqId?: string,
  ) => void;
  retryOtp?: (
    channel: string | null,
    onSuccess?: (data: unknown) => void,
    onFailure?: (error: unknown) => void,
    reqId?: string,
  ) => void;
  isCaptchaVerified?: () => boolean;
  getWidgetData?: () => unknown;
};

let loadPromise: Promise<void> | null = null;
let widgetInitialized = false;

/** MSG91 must init once per page — re-init races hCaptcha (`render=explicit` / network-error). */
function markWidgetReady(): void {
  widgetInitialized = true;
}

function resetWidgetSession(): void {
  widgetInitialized = false;
  loadPromise = null;
}

function buildConfiguration(): Record<string, unknown> {
  return {
    widgetId: msg91WebWidgetId(),
    tokenAuth: msg91WebWidgetAuthToken(),
    exposeMethods: true,
    captchaRenderId: MSG91_CAPTCHA_ELEMENT_ID,
    success: (data: unknown) => {
      console.log("[msg91] widget success", data);
    },
    failure: (error: unknown) => {
      console.warn("[msg91] widget failure", error);
      notifyCaptchaFailure(error);
    },
  };
}

function notifyCaptchaFailure(error: unknown) {
  const text = failureMessage(error).toLowerCase();
  if (
    text.includes("captcha") ||
    text.includes("network") ||
    text.includes("hcaptcha")
  ) {
    window.dispatchEvent(
      new CustomEvent(MSG91_CAPTCHA_ERROR_EVENT, {
        detail: failureMessage(error),
      }),
    );
  }
}

function waitForCaptchaSurface(timeoutMs = 12_000): Promise<boolean> {
  return new Promise((resolve) => {
    const started = Date.now();
    const tick = () => {
      const mount = document.getElementById(MSG91_CAPTCHA_ELEMENT_ID);
      const hasFrame =
        mount?.querySelector("iframe") != null ||
        mount?.querySelector("[data-hcaptcha-widget-id]") != null;
      if (hasFrame) {
        resolve(true);
        return;
      }
      if (Date.now() - started > timeoutMs) {
        resolve(false);
        return;
      }
      requestAnimationFrame(tick);
    };
    tick();
  });
}

function waitForCaptchaMount(timeoutMs = 8_000): Promise<void> {
  return new Promise((resolve, reject) => {
    const started = Date.now();
    const tick = () => {
      if (document.getElementById(MSG91_CAPTCHA_ELEMENT_ID)) {
        resolve();
        return;
      }
      if (Date.now() - started > timeoutMs) {
        reject(new Error("MSG91_CAPTCHA_MOUNT_TIMEOUT"));
        return;
      }
      requestAnimationFrame(tick);
    };
    tick();
  });
}

function delay(ms: number) {
  return new Promise<void>((resolve) => window.setTimeout(resolve, ms));
}

function normalizeIdentifier(phone10: string) {
  const digits = phone10.replace(/\D/g, "");
  if (digits.length === 10) return `91${digits}`;
  if (digits.length === 12 && digits.startsWith("91")) return digits;
  return digits;
}

function asRecord(data: unknown): Record<string, unknown> | null {
  return data && typeof data === "object"
    ? (data as Record<string, unknown>)
    : null;
}

function extractReqId(data: unknown): string {
  const record = asRecord(data);
  if (record) {
    for (const key of ["reqId", "req_id", "requestId", "message"]) {
      const value = record[key];
      if (typeof value === "string" && value.trim()) return value.trim();
    }
  }
  if (typeof data === "string" && data.trim()) return data.trim();
  throw new Error("MSG91_OTP_SESSION_INVALID");
}

function pickAccessToken(data: unknown): string | null {
  const record = asRecord(data);
  if (!record) {
    if (typeof data === "string" && data.trim().split(".").length >= 3) {
      return data.trim();
    }
    return null;
  }
  for (const key of ["access-token", "access_token", "accessToken", "token"]) {
    const value = record[key];
    if (typeof value === "string" && value.trim()) return value.trim();
  }
  const message = record.message;
  if (typeof message === "string" && message.trim().split(".").length >= 3) {
    return message.trim();
  }
  return null;
}

function failureMessage(error: unknown): string {
  if (typeof error === "string" && error.trim()) return error.trim();
  const record = asRecord(error);
  if (record?.message && typeof record.message === "string") return record.message;
  return "MSG91_OTP_FAILED";
}

async function loadOtpProviderScript(): Promise<void> {
  if (typeof window === "undefined") {
    throw new Error("MSG91_BROWSER_ONLY");
  }

  installCaptchaConsoleBridge();
  await waitForCaptchaMount();
  await delay(0);

  const w = window as Msg91Window;
  if (widgetInitialized && w.sendOtp && w.verifyOtp) {
    return;
  }

  const existing = document.querySelector<HTMLScriptElement>(
    'script[data-msg91-otp="true"]',
  );

  if (!existing) {
    let lastError: Error | null = null;
    for (const url of MSG91_SCRIPT_URLS) {
      try {
        await new Promise<void>((resolve, reject) => {
          const script = document.createElement("script");
          script.src = url;
          script.async = true;
          script.type = "text/javascript";
          script.dataset.msg91Otp = "true";
          script.onload = () => resolve();
          script.onerror = () => reject(new Error(`MSG91_PROVIDER_LOAD:${url}`));
          document.head.appendChild(script);
        });
        break;
      } catch (error) {
        lastError = error instanceof Error ? error : new Error(String(error));
      }
    }
    if (
      !document.querySelector('script[data-msg91-otp="true"]') &&
      lastError
    ) {
      throw lastError;
    }
  }

  const win = window as Msg91Window;
  if (typeof win.initSendOTP !== "function") {
    throw new Error("MSG91_SCRIPT_LOAD_FAILED");
  }

  win.initSendOTP(buildConfiguration());
  markWidgetReady();

  // MSG91 loads hCaptcha async; short settle avoids "render before api loaded".
  await delay(400);
  const surfaced = await waitForCaptchaSurface();
  if (!surfaced && isMsg91LocalhostHost()) {
    notifyCaptchaFailure("MSG91_CAPTCHA_LOCALHOST");
  }

  if (!win.sendOtp || !win.verifyOtp) {
    throw new Error("MSG91_METHODS_UNAVAILABLE");
  }
}

async function ensureMsg91Loaded(): Promise<Msg91Window> {
  if (!isMsg91WebConfigured()) {
    throw new Error("MSG91_WEB_WIDGET_NOT_CONFIGURED");
  }
  if (typeof window === "undefined") {
    throw new Error("MSG91_BROWSER_ONLY");
  }

  if (!loadPromise) {
    loadPromise = loadOtpProviderScript();
  }

  try {
    await loadPromise;
  } catch (error) {
    resetWidgetSession();
    throw error;
  }

  return window as Msg91Window;
}

/** Call on login mount so captcha can render before Send OTP. */
export async function prepareMsg91WebWidget(): Promise<void> {
  if (!isMsg91WebConfigured()) return;
  try {
    await ensureMsg91Loaded();
  } catch (error) {
    console.error("[msg91] prepare failed", error);
    notifyCaptchaFailure(error);
    throw error;
  }
}

/** Clear captcha mount and re-run MSG91 init (e.g. after hCaptcha network-error). */
export async function reloadMsg91WebWidget(): Promise<void> {
  resetWidgetSession();
  const mount = document.getElementById(MSG91_CAPTCHA_ELEMENT_ID);
  if (mount) mount.replaceChildren();

  const w = window as Msg91Window;
  delete (w as Partial<Msg91Window>).sendOtp;
  delete (w as Partial<Msg91Window>).verifyOtp;

  await prepareMsg91WebWidget();
}

export function isMsg91CaptchaVerified(): boolean {
  if (typeof window === "undefined") return false;
  const fn = (window as Msg91Window).isCaptchaVerified;
  if (typeof fn !== "function") {
    // Widget without captcha step
    return true;
  }
  try {
    return fn();
  } catch (error) {
    console.error("[msg91] isCaptchaVerified error", error);
    return false;
  }
}

function assertCaptchaIfRequired() {
  if (!isMsg91CaptchaVerified()) {
    throw new Error("MSG91_CAPTCHA_REQUIRED");
  }
}

export async function sendMsg91Otp(phone10: string): Promise<string> {
  const w = await ensureMsg91Loaded();
  if (!w.sendOtp) {
    throw new Error("MSG91_SEND_UNAVAILABLE");
  }
  assertCaptchaIfRequired();

  return new Promise((resolve, reject) => {
    w.sendOtp!(
      normalizeIdentifier(phone10),
      (data) => {
        try {
          resolve(extractReqId(data));
        } catch (err) {
          reject(err);
        }
      },
      (error) => reject(new Error(failureMessage(error))),
    );
  });
}

export async function resendMsg91Otp(reqId: string): Promise<string> {
  const w = await ensureMsg91Loaded();
  if (!w.retryOtp) {
    throw new Error("MSG91_RETRY_UNAVAILABLE");
  }
  assertCaptchaIfRequired();

  return new Promise((resolve, reject) => {
    w.retryOtp!(
      null,
      (data) => {
        try {
          resolve(extractReqId(data));
        } catch {
          resolve(reqId);
        }
      },
      (error) => reject(new Error(failureMessage(error))),
      reqId,
    );
  });
}

export async function verifyMsg91Otp(reqId: string, otp: string): Promise<string> {
  const w = await ensureMsg91Loaded();
  if (!w.verifyOtp) {
    throw new Error("MSG91_VERIFY_UNAVAILABLE");
  }

  const normalizedOtp = otp.replace(/\D/g, "");
  if (normalizedOtp.length !== VENDOR_OTP_LENGTH) {
    throw new Error("MSG91_OTP_LENGTH");
  }

  return new Promise((resolve, reject) => {
    w.verifyOtp!(
      normalizedOtp,
      (data) => {
        const token = pickAccessToken(data);
        if (!token) {
          reject(new Error("MSG91_ACCESS_TOKEN_MISSING"));
          return;
        }
        resolve(token);
      },
      (error) => reject(new Error(failureMessage(error))),
      reqId,
    );
  });
}
