# Proposed contract amendments — Billing Baba team decisions

This file records gaps between the frozen Nazdikwala ↔ Billing Baba integration contracts (`API_CONTRACTS.md`, `DATA_MODELS.md`) and decisions confirmed with the Billing Baba team. It does **not** amend those frozen documents.

## Summary

| Topic | Frozen contract (`API_CONTRACTS.md`) | BB team decision |
|-------|--------------------------------------|------------------|
| BB-INT-001 | `link/initiate` | Initiation (unchanged intent) |
| BB-INT-002 | `POST .../link/complete` | Connection management / status (not link complete) |
| BB-INT-003 | `GET .../status` | Credential issuance / exchange (`outbound_partner_secret` at exchange) |
| Verify | NW-INT-003 + proposed `.../nazdikwala/link/verify` with `link_challenge_id` | `POST /api/integrations/v1/link/verify` + `{ challenge_id, challenge }` → **authorization code** |
| Secrets | Single secret at link complete; rotate INT-012 | **Dual** secrets (each platform issues inbound for peer); revocation + rotation |
| HMAC | `timestamp + "." + body` | **+ nonce** + revocation checks (wire TBD; NW assumes `X-Integration-Nonce`, canonical `timestamp.nonce.body`) |
| Catalog | `BB-INT-020 .../catalog/items` | Existing BB items list fields: `id`, `barcode`, `sku`, `name`, `updated_at`, `status`, `base_unit`, `sale_price`, optional `media` |
| Base URL | `BILLING_BABA_API` = `/api/v1` | Integrations API under `/api/integrations/v1` (path prefix drift) |

## NW implementation notes (Phase A alignment)

- **Exchange path:** `BILLING_BABA_LINK_EXCHANGE_PATH` is required in production when `BILLING_BABA_FETCH_MOCK` is off; otherwise NW returns `503` / `BB_NOT_CONFIGURED`.
- **Verify auth:** Unauthenticated until BB publishes requirements (marked as assumption in code).
- **Exchange JSON:** Request/response field names are implemented per BB team verbal alignment; formal OpenAPI pending.
- **Reconnect:** NW reuses `integration_id` for `DISCONNECTED` / `ERROR` / `PENDING` rows; active `CONNECTED` → `409` `INTEGRATION_ALREADY_LINKED`.

## Action for contract owners

1. Amend `API_CONTRACTS.md` BB-INT-002 / BB-INT-003 IDs and paths when BB publishes final OpenAPI.
2. Add nonce and dual-credential semantics to HMAC + data model sections.
3. Confirm catalog field set against BB items API schema.

## NW Phase C/D implementation (env + semantics)

| Topic | Frozen contract | NW Phase C/D note |
|-------|-------------------|-------------------|
| Outbound webhook paths | BB routes not implemented | Env `BILLING_BABA_WEBHOOK_*_PATH` on `BILLING_BABA_API`; **ASSUMPTION: not confirmed by Ishu Sir** |
| Order status push after create | Only `sync.order.marketplace_created` documented | NW re-sends same event type with updated `order_payload.order_status` on NW status changes |
| `BB_NOT_CONFIGURED` | Some docs use `BILLING_BABA_UNAVAILABLE` | NW uses `BB_NOT_CONFIGURED` when API base/paths unset (mock off) |
