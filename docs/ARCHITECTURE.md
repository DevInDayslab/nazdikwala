# Nazdikwala Architecture

## Status and principles

Nazdikwala is a Bun-workspace monorepo with four clients and **one Fastify API**. The deployed code currently contains bootstrapped Flutter and Next.js applications plus a Fastify health endpoint. This document defines the approved target architecture; a component marked **planned** is not represented as a current endpoint or schema table.

Locked decisions: Bun workspaces; Flutter customer and vendor apps; Next.js App Router + TypeScript for vendor web and admin panel; Fastify + TypeScript; PostgreSQL + Drizzle ORM; Railway compute, PostgreSQL, and object storage; no Redis, Docker, NestJS, Kubernetes, `packages/` directory, public marketing site, or shared JavaScript package.

## System topology

```text
Flutter customer app ----\
Flutter vendor app -------\
Next.js vendor web --------> Railway Fastify API ---> Drizzle ---> Railway PostgreSQL
Next.js admin panel -------/           |                    |
                                           |                    +-- transactional data and ledger
                                           +--> Railway object storage (private media)
                                           +--> Razorpay (payments, webhooks, payouts)
                                           +--> WhatsApp Business API (operations)
                                           +--> Firebase Cloud Messaging (push)
                                           +--> Billing Baba (catalogue/POS sync, planned)
                                           +--> SMS provider (OTP/fallback, planned)
```

Each client owns its UI, state, and API client. Contract types remain local to each application until a deliberately versioned API contract is introduced; no shared JS package is created. The API owns authorization, business rules, payment state, integrations, and persistence. PostgreSQL is the system of record; no Redis is required or assumed.

## Applications

| Path | Runtime | Responsibility |
|---|---|---|
| `apps/customer-app` | Flutter/Dart | Customer discovery, cart, checkout, order tracking, trust flows |
| `apps/vendor-app` | Flutter/Dart | On-the-go storefront, catalogue, status, order, offer, and ad actions |
| `apps/vendor-web` | Next.js App Router/TypeScript | Desktop vendor operations and analytics |
| `apps/admin-panel` | Next.js App Router/TypeScript | Moderation, verification, disputes, campaigns, settlement operations |
| `backend` | Bun/Fastify/TypeScript | Single REST API and inbound webhook endpoint host |

The Next.js applications are separate Railway services when deployed. They must call the public API URL through server-safe and browser-safe configuration respectively; they do not connect to PostgreSQL or payment providers directly. Flutter applications receive the API base URL at build/runtime configuration and never contain privileged integration secrets.

## Backend design

Fastify is organized by bounded route/plugin areas: health, auth, users, vendors, catalogue, discovery, carts/orders, payments/webhooks, fulfillment, jobs, bookings, offers/ads, media, notifications, and administration. Each route validates input and produces a versioned REST response. Services coordinate domain logic; repositories use Drizzle only; integration adapters isolate Razorpay, WhatsApp, FCM, object storage, Billing Baba, and SMS.

Current implementation: `backend/src/server.ts` builds the app and listens on `0.0.0.0:${PORT}`; `backend/src/app.ts` registers structured logging, a central error handler, optional Drizzle connectivity, and `GET /health`. It uses `postgres` through Drizzle. No feature routes or application schema exist yet.

### Request flow

1. A client authenticates and calls the Fastify API over TLS, sending an access token and request/correlation ID where available.
2. A Fastify hook authenticates, applies role and vendor/resource authorization, validates the request, and applies rate limits appropriate to the action.
3. A route calls a service. The service uses a short PostgreSQL transaction for state changes that must be atomic, including inventory, order transition, ledger, or webhook idempotency changes.
4. The service returns a stable API envelope. It writes a domain event/outbox record in the same transaction when external work is required.
5. A worker/process loop (planned, using PostgreSQL outbox polling rather than Redis) delivers notifications, synchronizes integrations, and retries with bounded backoff. External webhooks re-enter Fastify, verify signatures, record their event IDs, and update state idempotently.

Long-running media transformation, payout reconciliation, and bulk broadcast work must not block HTTP requests. Railway service scaling is safe only after handlers use database constraints/idempotency; database-backed locks or unique keys coordinate singleton scheduled work.

### Discovery and location

Store the vendor's canonical point and service radius. PostgreSQL PostGIS is recommended for radius filtering and distance ordering; if it is not enabled, a validated latitude/longitude bounding-box query followed by distance calculation is the fallback. Discovery combines eligibility (verified/visible/open), category/text relevance, distance, rating, favourites, and sponsored placement. The 10-seller rule and maximum-three-ad rule are enforced server-side.

## Data and media

Drizzle defines the PostgreSQL schema and migrations in `backend`. Database credentials are server-only. PostgreSQL holds transactional records, audit history, outbox rows, and metadata; object storage holds product photos, menu images, documents, and approved media transformations. Database rows store object key, bucket, content type, size, checksum, ownership, and visibility, not a public secret-bearing URL.

The API issues short-lived, scoped upload/download URLs or proxies access after authorization. Object keys are namespaced by environment and owner, e.g. `prod/vendors/{vendorId}/products/{productId}/{uuid}`. Validate MIME type, size, and ownership before recording media. Antivirus/content moderation and image enhancement are planned asynchronous stages.

## Security and privacy

- Enforce HTTPS at Railway's edge; use secure headers, CORS allowlists per client origin, request body limits, and rate limits for auth, search abuse, media, and webhooks.
- Use short-lived signed access tokens with refresh/revocation design; hash secrets/OTP values and never log credentials, payment data, WhatsApp tokens, or signed media URLs.
- Enforce RBAC plus resource ownership: customers access their own data/orders; vendors access their organization and orders; delivery partners access assigned work; admins have audited scoped permissions.
- Treat Razorpay, WhatsApp, Billing Baba, and SMS callbacks as untrusted: verify the provider signature against the raw request payload, deduplicate provider event IDs, and return safe acknowledgements.
- Use idempotency keys for order creation, payment initiation, refunds, wallet top-ups, and mutation retries. Use database transactions and unique constraints for money and state transitions.
- Record immutable audit events for status, payment, ledger, moderation, and admin actions. Retain and delete personal/location data according to the product privacy policy and applicable law.

## Logging, observability, and reliability

Fastify emits structured JSON logs at `LOG_LEVEL`; current error handling logs the error and masks 5xx messages in production. Include timestamp, level, request ID, route, status, latency, actor/resource IDs where safe, and integration event IDs. Do not log PII, tokens, UPI credentials, or raw payment/webhook payloads.

Railway logs are the first operational surface. Add error tracking, uptime checks, and metrics/alerts for API 5xx rate, latency, database failures, queue/outbox backlog, webhook signature failures, payment reconciliation mismatch, and notification failures. `GET /health` is a lightweight liveness/readiness endpoint; it returns database state when `DATABASE_URL` is configured. A database error must make deployment health fail operationally even if the process is running.

## Deployment topology

Railway project services:

| Service | Exposure | Dependencies |
|---|---|---|
| API | Public domain | PostgreSQL, object storage, external integrations |
| PostgreSQL | Private Railway network | persistent volume/managed service |
| Object storage | S3-compatible API | private bucket and scoped credentials |
| Vendor web | Public domain | API public URL |
| Admin panel | Public domain with strict auth | API public URL |

The API listens on Railway-provided `PORT` and `0.0.0.0`; Railway's health check calls `/health`. Compute services are stateless. Persistent data and media are never stored on service-local disk. Flutter apps are built for iOS/Android distribution and consume the same public API.
