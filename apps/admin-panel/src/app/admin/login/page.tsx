import { Suspense } from "react";

import { AdminLoginForm } from "./login-form";

export default function AdminLoginPage() {
  return (
    <Suspense
      fallback={
        <main className="login-page">
          <section aria-busy="true" className="login-card" role="status">
            <span className="visually-hidden">Loading</span>
            <div className="login-form">
              <span className="placeholder-bar placeholder-bar-sm" />
              <span className="placeholder-bar placeholder-bar-value" />
              <span className="placeholder-bar placeholder-bar-md" />
              <span className="placeholder-bar placeholder-bar-sm" />
              <span className="placeholder-bar placeholder-bar-value" />
              <span className="placeholder-bar placeholder-bar-sm" />
              <span className="placeholder-bar placeholder-bar-value" />
              <span className="placeholder-bar placeholder-bar-value" />
            </div>
          </section>
        </main>
      }
    >
      <AdminLoginForm />
    </Suspense>
  );
}
