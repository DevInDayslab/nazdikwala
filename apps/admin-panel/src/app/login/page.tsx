"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

import { uiStyles } from "@/components/ui";
import { useAuth } from "@/lib/auth";

export default function LoginPage() {
  const { login } = useAuth();
  const router = useRouter();
  const [phone, setPhone] = useState("");
  const [accessToken, setAccessToken] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function handleSubmit(event: React.FormEvent) {
    event.preventDefault();
    setLoading(true);
    setError(null);
    try {
      await login(accessToken.trim(), phone.trim());
      router.replace("/");
    } catch (loginError) {
      setError(
        loginError instanceof Error ? loginError.message : "Login failed",
      );
    } finally {
      setLoading(false);
    }
  }

  return (
    <div
      style={{
        minHeight: "100vh",
        display: "grid",
        placeItems: "center",
        padding: 24,
        background: "#0f172a",
      }}
    >
      <form
        onSubmit={(event) => void handleSubmit(event)}
        style={{
          width: "min(420px, 100%)",
          background: "#fff",
          borderRadius: 16,
          padding: 28,
          display: "grid",
          gap: 14,
        }}
      >
        <div>
          <h1 style={{ margin: 0, fontSize: "1.5rem" }}>Nazdikwala Admin</h1>
          <p style={{ margin: "6px 0 0", color: "#64748b" }}>
            Sign in with MSG91 access token and an allowlisted admin phone.
          </p>
        </div>
        <label style={{ display: "grid", gap: 6 }}>
          <span>Phone (10 digits)</span>
          <input
            className={uiStyles.input}
            value={phone}
            onChange={(event) => setPhone(event.target.value)}
            placeholder="9999999999"
            required
          />
        </label>
        <label style={{ display: "grid", gap: 6 }}>
          <span>MSG91 access token</span>
          <input
            className={uiStyles.input}
            type="password"
            value={accessToken}
            onChange={(event) => setAccessToken(event.target.value)}
            placeholder="Paste access_token from MSG91 widget"
            required
          />
        </label>
        {error ? <div className={uiStyles.error}>{error}</div> : null}
        <button
          type="submit"
          className={uiStyles.btnPrimary}
          disabled={loading}
        >
          {loading ? "Signing in…" : "Sign in"}
        </button>
      </form>
    </div>
  );
}
