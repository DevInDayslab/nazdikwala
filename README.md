# Nazdikwala

Nazdikwala is a local commerce platform connecting customers with nearby shops, vendors, and services.

This monorepo contains the mobile apps, web dashboards, and shared API for the Nazdikwala ecosystem.

## Monorepo structure

```
nazdikwala/
├── apps/
│   ├── customer-app/    # Flutter — customer mobile app
│   ├── vendor-app/      # Flutter — vendor mobile app
│   ├── vendor-web/      # Next.js — vendor web dashboard
│   └── admin-panel/     # Next.js — admin panel
├── backend/             # Fastify + TypeScript API
└── docs/                # Project documentation
```

All four applications consume the same Fastify API in `backend/`.

## Technology stack

| Layer | Stack |
|-------|-------|
| Mobile | Flutter, Dart |
| Web | Next.js, TypeScript |
| API | Fastify, TypeScript, Bun |
| Database | PostgreSQL, Drizzle ORM |
| Deployment | Railway (backend, PostgreSQL, object storage) |

## Prerequisites

- [Bun](https://bun.sh) — JavaScript/TypeScript workspace and task runner
- [Flutter](https://flutter.dev) — mobile app development
- [PostgreSQL](https://www.postgresql.org) — local or Railway-hosted database

## Install dependencies

JavaScript/TypeScript (Bun workspaces):

```bash
bun install
```

Flutter apps manage their own dependencies:

```bash
cd apps/customer-app && flutter pub get
cd apps/vendor-app && flutter pub get
```

## Development commands

| Command | Description |
|---------|-------------|
| `bun run dev` | Start backend, vendor-web, and admin-panel |
| `bun run dev:backend` | Start the Fastify API |
| `bun run dev:vendor-web` | Start vendor web dashboard |
| `bun run dev:admin` | Start admin panel |
| `bun run dev:customer` | Run customer Flutter app |
| `bun run dev:vendor` | Run vendor Flutter app |
| `bun run build` | Build backend and Next.js apps |
| `bun run test` | Run backend and Next.js tests |
| `bun run lint` | Lint backend and Next.js apps |
| `bun run test:flutter` | Run Flutter tests |
| `bun run analyze:flutter` | Run Flutter static analysis |

## Running the backend

```bash
cp backend/.env.example backend/.env
# Set DATABASE_URL and other values as needed

bun run dev:backend
```

Health check: `GET http://localhost:3001/health`

## Running Next.js apps

```bash
bun run dev:vendor-web   # vendor dashboard
bun run dev:admin        # admin panel
```

## Running Flutter apps

```bash
bun run dev:customer
bun run dev:vendor
```

## Documentation

See the `docs/` directory for architecture, API, database, and deployment notes.
