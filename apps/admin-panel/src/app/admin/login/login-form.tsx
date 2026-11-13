"use client";

import { FormEvent, useState } from "react";
import { useSearchParams } from "next/navigation";

import { BrandLogo } from "@/components/brand-logo";
import {
  getApiErrorMessage,
  useAuth,
} from "@/features/auth/auth-context";

export function AdminLoginForm() {
  const { login } = useAuth();
  const searchParams = useSearchParams();
  const [identifier, setIdentifier] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(null);

    const trimmedIdentifier = identifier.trim();
    if (!trimmedIdentifier) {
      setError("Email or username is required.");
      return;
    }
    if (!password) {
      setError("Password is required.");
      return;
    }

    setIsSubmitting(true);
    try {
      await login(trimmedIdentifier, password, nextPath?.startsWith("/admin") ? nextPath : "/admin");
    } catch (loginError) {
      setError(getApiErrorMessage(loginError));
    } finally {
      setIsSubmitting(false);
    }
  }

  const nextPath = searchParams.get("next");

  return (
    <main className="login-page">
      <section className="login-card">
        <div className="login-header">
          <BrandLogo className="brand-logo" height={44} />
          <h1>Admin sign in</h1>
          <p className="muted">
            Use your admin email or username and password to access the
            dashboard.
          </p>
        </div>

        <form className="login-form" onSubmit={handleSubmit}>
          <label className="field">
            <span>Email or username</span>
            <input
              autoComplete="username"
              disabled={isSubmitting}
              id="identifier"
              name="identifier"
              onChange={(event) => setIdentifier(event.target.value)}
              placeholder="admin@gloxal.com"
              type="text"
              value={identifier}
            />
          </label>

          <label className="field">
            <span>Password</span>
            <input
              autoComplete="current-password"
              disabled={isSubmitting}
              id="password"
              name="password"
              onChange={(event) => setPassword(event.target.value)}
              placeholder="Enter your password"
              type="password"
              value={password}
            />
          </label>

          {error ? <p className="form-error">{error}</p> : null}

          <button className="primary-button" disabled={isSubmitting} type="submit">
            {isSubmitting ? "Signing in…" : "Sign in"}
          </button>
        </form>

        {nextPath ? (
          <p className="muted small">You will be redirected after sign in.</p>
        ) : null}
      </section>
    </main>
  );
}
