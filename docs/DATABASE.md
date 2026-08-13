# Database

## Stack

```
Fastify → Drizzle ORM → postgres driver → PostgreSQL
```

## Configuration

Set `DATABASE_URL` in `backend/.env` (see `backend/.env.example`).

## Schema

The Drizzle schema lives in `backend/src/db/schema.ts`.

No application tables have been created yet. Tables and migrations will be added during feature development.

## Hosting

PostgreSQL will be hosted on Railway for production.
