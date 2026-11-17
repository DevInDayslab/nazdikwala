# Nazdikwala — Billing Baba integration configuration

Contract auth env naming amendment **2026-11-09.5.2**. See mirror: `billing-baba/docs/integrations/NW_AUTH_CONFIG.md`.

Implementation lives in `backend/src/config/integration.config.ts`, `backend/src/integrations/`, and `backend/src/routes/billing-baba-integration.routes.ts`.

## Vendor feature flags

| Variable | Default | Purpose |
|----------|---------|---------|
| `BILLING_BABA_VENDOR_ROTATE_ENABLED` | `true` when `API_ENV` is not `production`; `false` in production | Gates `POST /v1/vendors/me/integrations/billing-baba/credentials/rotate` (NW-INT-012). Override with `1`/`0`. |

`POST /v1/vendors/me/integrations/billing-baba/partner/ping` is **not** gated by this flag.

## NW-INT-012 rotate semantics (implementation)

- Updates **inbound** verification only: `integration_partner_credentials` and `vendor_integrations.inbound_partner_secret_*` (previous secret honored for 24h grace).
- **Does not** change `outbound_partner_secret_*` (NW→BB signing unchanged).
- Billing Baba does **not** receive the new secret automatically; coordinate with BB operators or use BB-INT-012 on the BB side before the grace window ends for BB→NW traffic.
