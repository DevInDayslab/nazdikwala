# Integration environment migration (2026-11-10)

Mirror: `billing-baba/docs/integrations/ENV_MIGRATION.md`.

## Target shape

### Billing Baba (`apps/api/.env`)

```env
INTEGRATION_SECRET_ENCRYPTION_KEY=
INTEGRATION_PLATFORM_SECRET=
NAZDIKWALA_API_BASE_URL=
```

### Nazdikwala (`backend/.env`)

```env
INTEGRATION_SECRET_ENCRYPTION_KEY=
INTEGRATION_PLATFORM_SECRET=
BILLING_BABA_API_BASE_URL=
```

Removed (do not set): `BILLING_BABA_API` — use `BILLING_BABA_API_BASE_URL` only.

See the Billing Baba doc for old→new mapping, Railway steps, and rotation notes.
