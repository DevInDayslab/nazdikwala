# Deployment

## Platform

Nazdikwala will be deployed on **Railway**.

## Services

| Service | Platform | Notes |
|---------|----------|-------|
| Backend API | Railway | Fastify + Bun |
| PostgreSQL | Railway | Managed database |
| Object Storage | Railway | File uploads |
| Vendor Web | TBD | Next.js |
| Admin Panel | TBD | Next.js |
| Customer App | App stores | Flutter |
| Vendor App | App stores | Flutter |

## Environment Variables

See `backend/.env.example` for required configuration.

## CI

GitHub Actions runs build, lint, and test for backend and Next.js applications.

Flutter checks are run locally via `bun run analyze:flutter` and `bun run test:flutter`.
