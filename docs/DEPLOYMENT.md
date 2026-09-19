# Nazdikwala Deployment and Operations

## Platform and service model

Railway is the production platform for the Fastify API, managed PostgreSQL, Railway object storage, and the separately deployed Next.js vendor-web/admin-panel services. Flutter customer and vendor apps are built for their app stores and use the public Railway API. There is no Docker, Kubernetes, Redis, public marketing website, or second API service.

Current backend deployment configuration is `backend/railway.toml`: Railpack builds with `bun install`, starts with `bun run start`, checks `/health`, and restarts on failure. The backend currently starts Fastify at `0.0.0.0:${PORT}`. This binding is mandatory on Railway: binding only to `localhost` makes a healthy local process unreachable by Railway's proxy.

## Railway topology

| Railway service/resource | Source/runtime | Exposure | Required connection |
|---|---|---|---|
| API | `backend`, Bun + Fastify | Public Railway domain | PostgreSQL, object storage, integrations |
| PostgreSQL | Railway managed database | Private network only | `DATABASE_URL` supplied to API |
| Object storage | Railway S3-compatible bucket | Private API endpoint | API credentials only |
| Vendor web | `apps/vendor-web`, Next.js | Public domain | API base URL |
| Admin panel | `apps/admin-panel`, Next.js | Public domain | API base URL, administrator identity provider/API auth |

Create separate Railway environments for development/staging/production. Do not point staging at production databases, buckets, Razorpay keys, or WhatsApp numbers. Prefix object keys by environment and set separate public domains/origin allowlists.

## API build, start, port, and health check

Railway injects `PORT`; do not hard-code a production port or set a conflicting fixed value in Railway. Local default is `PORT=8080` as in `backend/.env.example`.

```toml
[build]
builder = "RAILPACK"
buildCommand = "bun install"

[deploy]
startCommand = "bun run start"
healthcheckPath = "/health"
healthcheckTimeout = 100
restartPolicyType = "ON_FAILURE"
```

The current `start` script runs `bun run src/server.ts`; the build also emits `backend/dist`. Keep the start command and compilation approach aligned if this changes. `GET /health` returns `status`, `environment`, and, when configured, database connectivity. Railway should route its health check to this exact endpoint. Investigate `database: "error"` immediately even if the process has not restarted.

## Environment variables

Set secrets in Railway service/environment variables, never in Git, client bundles, logs, or checked-in `.env` files. `backend/.env.example` is the canonical current list:

| Variable | Required | Purpose |
|---|---:|---|
| `PORT` | Railway-provided | TCP port Fastify listens on. |
| `NODE_ENV` | yes | `development`, `test`, or `production`; controls error exposure/logging behaviour. |
| `API_ENV` | yes | Human-readable environment returned by health check. |
| `LOG_LEVEL` | yes | Fastify structured log level; `info` in normal production, `debug` only temporarily. |
| `DATABASE_URL` | production yes | Railway PostgreSQL connection string; server-only. |
| `JWT_SECRET` | production yes | Access-token signing secret; must not use the dev default. Generate with `openssl rand -base64 48`. |
| `JWT_REFRESH_SECRET` | production yes | Refresh-token signing secret; separate from `JWT_SECRET`. |
| `CORS_ORIGINS` | production yes | Comma-separated browser origins allowed to call the API (e.g. admin/vendor web domains). |
| `OBJECT_STORAGE_ENDPOINT` | when media enabled | S3-compatible Railway endpoint. |
| `OBJECT_STORAGE_BUCKET`, `OBJECT_STORAGE_REGION` | when media enabled | Target bucket and region. |
| `OBJECT_STORAGE_ACCESS_KEY`, `OBJECT_STORAGE_SECRET_KEY` | when media enabled | Scoped server-only object storage credentials. |
| `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET` | when Razorpay enabled | Payment API and webhook verification. |
| `GEMINI_API_KEY` | when visual search or photo enhance enabled | Same key for vendor product-photo enhancement and customer visual search. If unset, `POST /v1/visual-search/identify` returns empty matches (`providerAvailable: false`) and enhance returns 422. |
| `WHATSAPP_API_URL`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_BUSINESS_ACCOUNT_ID` | when WhatsApp enabled | WhatsApp Business integration. |
| `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL`, `FCM_PRIVATE_KEY` | when FCM enabled | Firebase Admin / FCM HTTP v1 service-account fields. Preserve `\n` in the private key. Inbox rows are always written; FCM delivery is skipped until these are set. |

### Firebase client apps (customer + vendor Flutter)

There is no Firebase project checked into this repo. Real push (banner when backgrounded/killed) needs files you download from the Firebase Console — they cannot be generated here:

1. Create (or reuse) a Firebase project.
2. Add Android apps `com.nazdikwala.customer` and `com.nazdikwala.vendor`, download each `google-services.json` to `apps/customer-app/android/app/` and `apps/vendor-app/android/app/`.
3. Add iOS apps with the Runner bundle IDs, download each `GoogleService-Info.plist` to `apps/customer-app/ios/Runner/` and `apps/vendor-app/ios/Runner/`.
4. Uncomment `com.google.gms.google-services` in each app’s `android/settings.gradle.kts` and `android/app/build.gradle.kts`.
5. Put the same project’s service account on the API: `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL`, `FCM_PRIVATE_KEY`.

### Google Sign-In (customer app)

1. In Google Cloud / Firebase for project `nazdikwala-26`, enable Google Sign-In and add an **Android** OAuth client for `com.nazdikwala.customer` with your debug/release SHA-1.
2. Add a **Web** OAuth client — its client ID is the Flutter `serverClientId` (needed so Android returns an ID token).
3. Re-download `google-services.json` so `oauth_client` is populated.
4. Set backend `GOOGLE_CLIENT_IDS` to a comma-separated list of those client IDs (Web + Android).
5. Optionally put `GOOGLE_SERVER_CLIENT_ID` in `apps/customer-app/assets/config/device.json` or pass `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.

Until OAuth clients exist, the Google button will fail with a configuration error from the Google Sign-In SDK.

Until those files and env vars exist, `Firebase.initializeApp()` fails closed (apps still run), `POST /v1/me/devices` is skipped when there is no FCM token, and the API still stores in-app inbox rows without sending FCM.

Planned additions must be named and documented before use: SMS credentials, Billing Baba credentials, error-monitoring DSN, and explicit webhook verification settings. Use Railway variable references for internal services where available. Rotate keys after suspected exposure and replay/disable affected webhooks as needed.

For Next.js, expose only intentionally public configuration with `NEXT_PUBLIC_` (typically the API URL); server-only variables must not be prefixed `NEXT_PUBLIC_`. Flutter build configuration similarly contains only public API endpoint/environment values, never database, storage, Razorpay secret, or messaging credentials.

## Database migrations and releases

The repository has no schema tables or migration scripts yet. Before enabling feature traffic, add Drizzle migration generation and an explicit non-interactive migration command. The production release procedure is:

1. Merge reviewed code, migration, and rollback/forward remediation plan.
2. Back up/verify the target Railway database and test the migration on staging.
3. Deploy compatible application code (expand phase when required).
4. Run the committed Drizzle migration exactly once against the target `DATABASE_URL`; migration locking/journal prevents concurrent runners.
5. Confirm `/health`, migration journal, key smoke paths, and error logs.
6. Only after all old application versions are gone, perform a separately reviewed contract/destructive migration.

Never use schema push/sync shortcuts or an application startup migration for production. Never run destructive DDL without a backup, retention decision, and a tested recovery path. Money/ledger corrections are compensating entries, not edited historical rows.

## CI/CD

Every pull request should run, from the repository root:

```bash
bun install
bun run lint
bun run test
bun run build
bun run analyze:flutter
bun run test:flutter
```

CI must also validate Drizzle migration generation/drift and test migrations against an ephemeral PostgreSQL database once migrations exist. Railway deploys only after required checks pass; production deployments require a reviewed change and successful staging health/smoke verification. Pin Bun and Flutter versions in CI when the project introduces toolchain management. Avoid copying secrets into CI logs; use protected environment secrets and separate staging/production deployment credentials.

Post-deploy smoke checks: API `/health`; authenticated API request after auth is implemented; database connectivity; object-storage signed upload/download in a non-production test namespace; webhook signature verification with provider test events; and vendor/admin web page/API connectivity.

## Logging, monitoring, and operations

Fastify currently writes structured logs through its logger and logs handled errors. Set `LOG_LEVEL=info` in production. Include request ID, route, status, latency, environment, and safe resource IDs; redact authorization headers, cookies, tokens, database URLs, storage credentials, payment/UPI data, phone numbers, exact customer addresses, and raw webhook payloads.

Use Railway logs for deploy/startup/runtime diagnosis, then add centralized error tracking and alerts. Alert on health failures, deploy failures/restarts, elevated 5xx/latency, PostgreSQL connection failures, database storage pressure, webhook signature/processing failures, payment reconciliation mismatch, outbox retry backlog, failed notifications, and object-storage errors. Retain audit/ledger logs according to the data-retention policy.

## Troubleshooting

| Symptom | Likely cause | Action |
|---|---|---|
| Railway deployment has no reachable service | Fastify bound to localhost or wrong port | Verify `app.listen({ host: "0.0.0.0", port: config.port })`, allow Railway `PORT`, and inspect startup log. |
| Health check fails | Bad start command, `/health` mismatch, slow start, DB error | Confirm `backend/railway.toml`, call `/health`, inspect its `database` field and Railway logs. |
| API starts but database is unavailable | Missing/incorrect `DATABASE_URL`, network reference, exhausted connections | Validate Railway variable reference, test connectivity safely, review client lifecycle/pool usage. |
| Build fails on Railway | Unsupported dependency/toolchain or workspace install issue | Reproduce `bun install && bun run build` locally/CI; retain Railpack and workspace-root lock/config consistency. |
| Object upload fails | Endpoint/bucket/region/credential mismatch or expired signed URL | Verify all five storage variables, bucket policy, clock, key prefix, and API authorization. |
| Webhook events duplicate or fail | Signature configuration mismatch or no idempotency record | Verify raw-body signature before parse, provider secret, external event ID uniqueness, and retry logs. |
| Next.js client cannot call API | Wrong public API URL or CORS allowlist | Set environment-specific API URL, deploy matching origins, and keep privileged values server-only. |
| Flutter release points to the wrong API | Build-time configuration not changed per flavor/environment | Check release build variables and test a production-like signed build before store submission. |

## Incident basics

For a customer-impacting incident: acknowledge impact, freeze risky deployments, inspect Railway deploy/runtime logs and `/health`, identify affected environment and data scope, rotate exposed credentials if relevant, and communicate status. Do not manually change order/payment/ledger rows to “fix” an incident. Use audited admin actions, provider reconciliation, or compensating ledger entries; document the timeline and follow-up prevention work after recovery.
