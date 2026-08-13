# Architecture

## Overview

Nazdikwala is a monorepo with four client applications and one shared API.

## Applications

| Application | Type | Purpose |
|-------------|------|---------|
| `apps/customer-app` | Flutter | Customer mobile app |
| `apps/vendor-app` | Flutter | Vendor mobile app |
| `apps/vendor-web` | Next.js | Vendor web dashboard |
| `apps/admin-panel` | Next.js | Admin panel |

## API

A single Fastify API in `backend/` serves all four applications.

```
Customer Flutter ──┐
Vendor Flutter ────┼──► Fastify API ──► Drizzle ORM ──► PostgreSQL
Vendor Next.js ────┤
Admin Next.js ─────┘
```

## Infrastructure

- **Railway** — backend deployment, PostgreSQL, object storage
- **Razorpay** — payments (future)
- **WhatsApp Business API** — messaging (future)
- **Firebase Cloud Messaging** — push notifications (future)

## Workspace

- **Bun** manages JavaScript/TypeScript workspaces and task orchestration
- **Flutter/Dart tooling** manages mobile app dependencies independently
