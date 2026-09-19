"use client";

import { FormEvent, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";

import { getApiErrorMessage, useAuth } from "@/features/auth/auth-context";
import { API_BASE } from "@/lib/api-client";
import {
  checkVendorPhone,
  loginVendorWithMsg91,
  requestVendorOtp,
  verifyVendorOtp,
} from "@/lib/vendor-api";
import {
  allowsBackendOtp,
  tenDigitPhone,
  vendorHomeDestination,
} from "@/lib/vendor-home";

const MSG91_WIDGET_ID = process.env.NEXT_PUBLIC_MSG91_WIDGET_ID ?? "";
const MSG91_WIDGET_AUTH = process.env.NEXT_PUBLIC_MSG91_WIDGET_AUTH_TOKEN ?? "";
const USE_DEV_OTP = process.env.NEXT_PUBLIC_USE_DEV_OTP === "true";

export function VendorLoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { setUser, refreshVendor } = useAuth();
  const [phone, setPhone] = useState("");
  const [otp, setOtp] = useState("");
  const [step, setStep] = useState<"phone" | "otp">("phone");
  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  const backendOtp = useMemo(
    () =>
      allowsBackendOtp({
        apiBaseUrl: API_BASE,
        msg91Configured: Boolean(MSG91_WIDGET_ID && MSG91_WIDGET_AUTH),
        useDevOtp: USE_DEV_OTP,
      }),
    [],
  );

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
    setIsSubmitting(true);
    try {
      const check = await checkVendorPhone(normalized);
      if (check.allowed === false) {
        setError(check.message ?? "This number cannot be used for vendor login.");
        return;
      }
      if (backendOtp) {
        await requestVendorOtp(normalized);
        setStep("otp");
        return;
      }
      setError(
        "MSG91 widget is not configured for this environment. Set NEXT_PUBLIC_USE_DEV_OTP=true for local OTP.",
      );
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setIsSubmitting(false);
    }
  }

  async function handleOtp(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);
    const normalized = tenDigitPhone(phone);
    if (otp.replace(/\D/g, "").length < 4) {
      setError("Enter the OTP sent to your phone.");
      return;
    }
    setIsSubmitting(true);
    try {
      const session = backendOtp
        ? await verifyVendorOtp(normalized, otp.replace(/\D/g, ""))
        : await loginVendorWithMsg91(normalized, otp);
      if (session.user.role !== "VENDOR") {
        setError("This account is not a vendor account.");
        return;
      }
      setUser(session.user);
      await goHome();
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <main className="login-page">
      <section className="login-card">
        <div className="login-header">
          <p className="eyebrow">Nazdikwala</p>
          <h1>Vendor sign in</h1>
          <p className="muted">
            Use the same phone OTP flow as the vendor app. Local/dev uses backend
            OTP.
          </p>
        </div>
        {step === "phone" ? (
          <form className="login-form" onSubmit={handlePhone}>
            <label className="field">
              <span>Mobile number</span>
              <input
                autoComplete="tel"
                disabled={isSubmitting}
                inputMode="numeric"
                maxLength={10}
                onChange={(event) => setPhone(event.target.value)}
                placeholder="9876543210"
                value={phone}
              />
            </label>
            {error ? <p className="form-error">{error}</p> : null}
            <button className="primary-button" disabled={isSubmitting} type="submit">
              {isSubmitting ? "Sending…" : "Send OTP"}
            </button>
          </form>
        ) : (
          <form className="login-form" onSubmit={handleOtp}>
            <label className="field">
              <span>OTP for +91 {tenDigitPhone(phone)}</span>
              <input
                autoComplete="one-time-code"
                disabled={isSubmitting}
                inputMode="numeric"
                onChange={(event) => setOtp(event.target.value)}
                placeholder="Enter OTP"
                value={otp}
              />
            </label>
            {error ? <p className="form-error">{error}</p> : null}
            <button className="primary-button" disabled={isSubmitting} type="submit">
              {isSubmitting ? "Verifying…" : "Verify"}
            </button>
            <button
              className="secondary-button"
              disabled={isSubmitting}
              onClick={() => {
                setStep("phone");
                setOtp("");
                setError(null);
              }}
              type="button"
            >
              Change number
            </button>
          </form>
        )}
      </section>
    </main>
  );
}
