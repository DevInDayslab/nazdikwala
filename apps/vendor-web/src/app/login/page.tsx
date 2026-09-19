import { Suspense } from "react";

import { VendorLoginForm } from "@/features/auth/login-form";

export default function LoginPage() {
  return (
    <Suspense
      fallback={
        <main className="login-page">
          <section className="login-card">
            <p className="muted">Loading…</p>
          </section>
        </main>
      }
    >
      <VendorLoginForm />
    </Suspense>
  );
}
