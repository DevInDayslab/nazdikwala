# vendor-web

Desktop vendor operations dashboard. Next.js App Router on port **3002**.

Talks to the same Fastify `/v1` vendor APIs as the Flutter vendor app. Copy `.env.example` to `.env.local`, set `NEXT_PUBLIC_API_BASE_URL`, and add your **MSG91 web widget** credentials (`NEXT_PUBLIC_MSG91_WEB_WIDGET_ID`, `NEXT_PUBLIC_MSG91_WEB_WIDGET_AUTH_TOKEN`).

```bash
bun install
bun run dev
```

Open http://localhost:3002 and sign in with your vendor mobile number (MSG91 OTP). Allow `http://localhost:3002` in backend `CORS_ORIGINS`.
