"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";

import { VendorOtpInput } from "@/components/auth/vendor-otp-input";
import { BrandLogo } from "@/components/brand-logo";
import { useAuth } from "@/features/auth/auth-context";
import {
  buildDevLoginRedirectUrl,
  devLoginAlternateHostLabel,
  devLoginAlternateUrl,
  shouldAutoRedirectLocalhostLogin,
} from "@/lib/dev-login-origin";
import { isMsg91WebConfigured } from "@/lib/msg91-config";
import {
  isMsg91CaptchaVerified,
  isMsg91LocalhostHost,
  MSG91_CAPTCHA_ELEMENT_ID,
  MSG91_CAPTCHA_ERROR_EVENT,
  prepareMsg91WebWidget,
  reloadMsg91WebWidget,
  resendMsg91Otp,
  sendMsg91Otp,
  verifyMsg91Otp,
  VENDOR_OTP_LENGTH,
} from "@/lib/msg91-otp-service";
import { checkVendorPhone, loginVendorWithMsg91 } from "@/lib/vendor-api";
import { vendorLoginErrorMessage } from "@/lib/vendor-login-errors";
import { tenDigitPhone, vendorHomeDestination } from "@/lib/vendor-home";

type LoginStep = "phone" | "otp";

export function VendorLoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { setUser, refreshVendor } = useAuth();
  const [phone, setPhone] = useState("");
  const [otp, setOtp] = useState("");
  const [reqId, setReqId] = useState("");
  const [step, setStep] = useState<LoginStep>("phone");
  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [secondsRemaining, setSecondsRemaining] = useState(0);
  const [captchaReady, setCaptchaReady] = useState(false);
  const [widgetReady, setWidgetReady] = useState(false);
  const [captchaHint, setCaptchaHint] = useState<string | null>(null);
  const [reloadingCaptcha, setReloadingCaptcha] = useState(false);
  const [onLocalhost, setOnLocalhost] = useState(false);

  const devLoginUrl = devLoginAlternateUrl("/login");
  const devLoginHost = devLoginAlternateHostLabel();

  useEffect(() => {
    setOnLocalhost(isMsg91LocalhostHost());
    if (shouldAutoRedirectLocalhostLogin()) {
      const target = buildDevLoginRedirectUrl();
      if (target) window.location.replace(target);
    }
  }, []);

  useEffect(() => {
    if (!isMsg91WebConfigured()) {
      console.error(
        "[vendor-login] Web MSG91 widget is not configured. Set NEXT_PUBLIC_MSG91_WEB_WIDGET_ID and NEXT_PUBLIC_MSG91_WEB_WIDGET_AUTH_TOKEN in .env.local",
      );
      return;
    }

    const onCaptchaError = (event: Event) => {
      const detail = (event as CustomEvent<string>).detail;
      setCaptchaHint(vendorLoginErrorMessage(detail, "send"));
      setCaptchaReady(false);
    };

    window.addEventListener(MSG91_CAPTCHA_ERROR_EVENT, onCaptchaError);

    let cancelled = false;
    const mountTimer = window.setTimeout(() => {
      if (cancelled) return;
      void prepareMsg91WebWidget()
        .then(() => {
          if (cancelled) return;
          setWidgetReady(true);
          setCaptchaHint(null);
        })
        .catch((err) => {
          if (cancelled) return;
          setCaptchaHint(vendorLoginErrorMessage(err, "send"));
        });
    }, 50);

    const poll = window.setInterval(() => {
      const verified = isMsg91CaptchaVerified();
      setCaptchaReady(verified);
      if (verified) setCaptchaHint(null);
    }, 400);

    return () => {
      cancelled = true;
      window.clearTimeout(mountTimer);
      window.removeEventListener(MSG91_CAPTCHA_ERROR_EVENT, onCaptchaError);
      window.clearInterval(poll);
    };
  }, []);

  async function retryCaptcha() {
    setReloadingCaptcha(true);
    setError(null);
    setCaptchaHint(null);
    setCaptchaReady(false);
    setWidgetReady(false);
    try {
      await reloadMsg91WebWidget();
      setWidgetReady(true);
    } catch {
      setCaptchaHint(
        "Still couldn't load the security check. Try another browser or network.",
      );
    } finally {
      setReloadingCaptcha(false);
    }
  }

  useEffect(() => {
    if (step !== "otp" || secondsRemaining <= 0) return;
    const timer = setInterval(() => {
      setSecondsRemaining((s) => (s > 0 ? s - 1 : 0));
    }, 1000);
    return () => clearInterval(timer);
  }, [step, secondsRemaining]);

  async function goHome() {
    const vendor = await refreshVendor();
    const dest = vendorHomeDestination(vendor);
    const next = searchParams.get("next");
    router.replace(next && next.startsWith("/") ? next : dest);
  }

  async function handlePhone(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);
    const normalized = tenDigitPhone(phone);
    if (normalized.length !== 10) {
      setError("Enter a 10-digit mobile number.");
      return;
    }
    if (!isMsg91WebConfigured()) {
      setError("Sign-in isn't available right now. Please try again later.");
      return;
    }
    setIsSubmitting(true);
    try {
      try {
        const check = await checkVendorPhone(normalized);
        if (check.allowed === false) {
          setError(
            check.message ?? "This number can't be used for vendor sign-in.",
          );
          return;
        }
      } catch (err) {
        setError(vendorLoginErrorMessage(err, "phone-check"));
        return;
      }

      const id = await sendMsg91Otp(normalized);
      setReqId(id);
      setStep("otp");
      setOtp("");
      setSecondsRemaining(30);
    } catch (err) {
      setError(vendorLoginErrorMessage(err, "send"));
    } finally {
      setIsSubmitting(false);
    }
  }

  async function verifyWithOtp(code: string) {
    if (code.length !== VENDOR_OTP_LENGTH || isSubmitting) return;
    setError(null);
    setIsSubmitting(true);
    const normalized = tenDigitPhone(phone);
    try {
      const accessToken = await verifyMsg91Otp(reqId, code);
      const session = await loginVendorWithMsg91(normalized, accessToken);
      if (session.user.role !== "VENDOR") {
        setError("This number isn't registered as a vendor account.");
        return;
      }
      setUser(session.user);
      await goHome();
    } catch (err) {
      setError(vendorLoginErrorMessage(err, "verify"));
    } finally {
      setIsSubmitting(false);
    }
  }

  async function handleOtp(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    await verifyWithOtp(otp.replace(/\D/g, ""));
  }

  async function handleResend() {
    if (isSubmitting || secondsRemaining > 0) return;
    setError(null);
    setIsSubmitting(true);
    try {
      const id = await resendMsg91Otp(reqId);
      setReqId(id);
      setSecondsRemaining(30);
      setOtp("");
    } catch (err) {
      setError(vendorLoginErrorMessage(err, "resend"));
    } finally {
      setIsSubmitting(false);
    }
  }

  const phoneValid = tenDigitPhone(phone).length === 10;
  const sendDisabled =
    isSubmitting || !widgetReady || !captchaReady || !phoneValid;

  return (
    <main className="login-page">
      <section className="login-card">
        <header className="login-header">
          <BrandLogo className="login-logo brand-logo" height={52} variant="wordmark" />
          <p className="login-kicker">Vendor panel</p>
          <h1>Sign in</h1>
          <p className="login-lead">
            Enter the mobile number registered with your shop. We&apos;ll text you a
            one-time code.
          </p>
        </header>

        {onLocalhost ? (
          <aside className="login-localhost-tip">
            <p className="login-localhost-tip-title">Developing locally?</p>
            <p className="login-localhost-tip-copy">
              The security check often fails on <strong>localhost</strong>. Use your
              machine&apos;s network address from the dev server, or staging.
            </p>
            {devLoginUrl ? (
              <a className="login-dev-open-link" href={devLoginUrl}>
                Open sign-in on {devLoginHost ?? "network URL"}
              </a>
            ) : (
              <p className="login-localhost-tip-copy small">
                Set <code>NEXT_PUBLIC_DEV_LOGIN_ORIGIN</code> in{" "}
                <code>.env.local</code> (see terminal &quot;Network&quot; line) for a
                one-click link.
              </p>
            )}
          </aside>
        ) : null}

        {step === "phone" ? (
          <form className="login-form" onSubmit={handlePhone}>
            <label className="field login-field">
              <span>Mobile number</span>
              <div className="phone-field-row login-phone-row">
                <span className="phone-prefix" aria-hidden>
                  +91
                </span>
                <input
                  aria-label="10-digit mobile number"
                  autoComplete="tel-national"
                  disabled={isSubmitting}
                  inputMode="numeric"
                  maxLength={10}
                  onChange={(event) =>
                    setPhone(event.target.value.replace(/\D/g, "").slice(0, 10))
                  }
                  placeholder="10-digit number"
                  value={phone}
                />
              </div>
            </label>

            <div className="login-captcha-panel">
              <div className="login-captcha-heading">
                <span className="login-captcha-label">Security check</span>
                {!widgetReady ? (
                  <span className="login-captcha-status">Loading…</span>
                ) : captchaReady ? (
                  <span className="login-captcha-status is-ready">Ready</span>
                ) : (
                  <span className="login-captcha-status">Required</span>
                )}
              </div>
              <div
                className="login-captcha-mount"
                id={MSG91_CAPTCHA_ELEMENT_ID}
              />
              {captchaHint ? (
                <p className="login-inline-error" role="alert">
                  {captchaHint}
                </p>
              ) : !captchaReady && widgetReady ? (
                <p className="login-captcha-hint">
                  Tick the box above to continue.
                </p>
              ) : null}
              {captchaHint || !widgetReady ? (
                <button
                  className="login-text-button"
                  disabled={reloadingCaptcha}
                  onClick={() => void retryCaptcha()}
                  type="button"
                >
                  {reloadingCaptcha ? "Retrying…" : "Retry security check"}
                </button>
              ) : null}
            </div>

            {error ? (
              <p className="login-inline-error" role="alert">
                {error}
              </p>
            ) : null}

            <button
              className="primary-button login-submit"
              disabled={sendDisabled}
              type="submit"
            >
              {isSubmitting ? "Sending…" : "Send OTP"}
            </button>
            {sendDisabled && !isSubmitting && widgetReady ? (
              <p className="login-submit-hint">
                {!phoneValid
                  ? "Enter your 10-digit mobile number."
                  : !captchaReady
                    ? "Complete the security check first."
                    : null}
              </p>
            ) : null}
          </form>
        ) : (
          <form className="login-form" onSubmit={handleOtp}>
            <p className="login-otp-lead">
              Code sent to{" "}
              <strong>+91 {tenDigitPhone(phone)}</strong>
            </p>
            <VendorOtpInput
              disabled={isSubmitting}
              hasError={Boolean(error)}
              onChange={setOtp}
              onComplete={(code) => void verifyWithOtp(code)}
              value={otp}
            />
            {error ? (
              <p className="login-inline-error" role="alert">
                {error}
              </p>
            ) : null}
            <button
              className="primary-button login-submit"
              disabled={
                isSubmitting ||
                otp.replace(/\D/g, "").length !== VENDOR_OTP_LENGTH
              }
              type="submit"
            >
              {isSubmitting ? "Verifying…" : "Verify & sign in"}
            </button>
            <div className="otp-actions-row">
              <button
                className="login-text-button"
                disabled={isSubmitting || secondsRemaining > 0}
                onClick={() => void handleResend()}
                type="button"
              >
                {secondsRemaining > 0
                  ? `Resend in ${secondsRemaining}s`
                  : "Resend OTP"}
              </button>
              <button
                className="login-text-button"
                disabled={isSubmitting}
                onClick={() => {
                  setStep("phone");
                  setOtp("");
                  setReqId("");
                  setError(null);
                  setSecondsRemaining(0);
                }}
                type="button"
              >
                Change number
              </button>
            </div>
          </form>
        )}

        <p className="login-footer-note">
          Gloxal vendor accounts only. Need help? Contact support from the app.
        </p>
      </section>
      <a className="login-site-link" href="https://www.gloxal.com">
        ← www.gloxal.com
      </a>
    </main>
  );
}
