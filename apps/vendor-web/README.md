# vendor-web

Desktop vendor operations dashboard. Next.js App Router on port **3002**.

Talks to the same Fastify `/v1` vendor APIs as the Flutter vendor app. Copy `.env.example` to `.env.local` and point `NEXT_PUBLIC_API_BASE_URL` at the API (`http://localhost:8080/v1`).

```bash
bun install
bun run dev
```

Open http://localhost:3002 and sign in with vendor phone OTP (local/dev uses `POST /v1/auth/vendor/otp/*`). Allow `http://localhost:3002` in backend `CORS_ORIGINS`.
