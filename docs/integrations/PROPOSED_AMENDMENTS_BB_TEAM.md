# Proposed contract amendments — Billing Baba team decisions

This file records gaps between the frozen Nazdikwala ↔ Billing Baba integration contracts (`API_CONTRACTS.md`, `DATA_MODELS.md`) and decisions confirmed with the Billing Baba team. It does **not** amend those frozen documents.

## Billing Baba P0 (required for non-mock catalog / orders / inventory)

Until these ship on Billing Baba `apps/api`, Nazdikwala stays **CONNECTED** after pairing but reconcile and outbox hit catalog 404 or `PEER_NOT_READY`:

1. `GET /api/v1/integrations/nazdikwala/catalog/items` (Partner-HMAC, paginated).
2. `POST /api/v1/webhooks/nazdikwala/orders` and movement path aligned with NW `BILLING_BABA_WEBHOOK_*_PATH`.
3. Post-commit emitters to `POST {NAZDIKWALA}/v1/webhooks/billing-baba` (`sync.product_item.*`, inventory).
4. `online_orders` ingest + operator accept/finalize (B7–B8).

## Summary

| Topic | Frozen contract (`API_CONTRACTS.md`) | BB team decision |
|-------|--------------------------------------|------------------|
| BB-INT-001 | `link/initiate` | Initiation (unchanged intent) |
| BB-INT-002 | `POST .../link/complete` | Frozen doc vs old BB team notes diverged — **NW implements BB code:** BB-INT-002 = `link/complete`, BB-INT-003 = status |
| BB-INT-003 | `GET .../status` | See BB-INT-002 row (contract numbering mismatch logged here only) |
| Link flow (legacy) | NW-INT-003 + `link/verify` | BB: `preview` / `authorize` / `complete` — see amendment log |
| Secrets | Single secret at link complete; rotate INT-012 | **Dual** secrets (each platform issues inbound for peer); revocation + rotation |
| HMAC | `timestamp + "." + body` | NW aligned to **BB implemented code**: `{unix_seconds}.{raw_utf8_body}` (nonce header only, not in MAC). **ASSUMPTION: not confirmed by Ishu.** |
| Catalog | `BB-INT-020 .../catalog/items` | Existing BB items list fields: `id`, `barcode`, `sku`, `name`, `updated_at`, `status`, `base_unit`, `sale_price`, optional `media` |
| Base URL | `BILLING_BABA_API_BASE_URL` = `…/api/v1` | Link, catalog, outbox share this origin |

## Amendment log (NW implementation)

- **2026-11-10 — HMAC:** Aligned NW sign/verify to Billing Baba implemented code (`timestamp.body`, SHA-256 hex, secret as UTF-8 string not base64-decoded); nonce in header only, not in MAC. Canonical module: `backend/src/utils/partner-hmac.ts`. Test vector in `backend/tests/fixtures/hmac-test-vector.json` — **ASSUMPTION: not confirmed by Ishu.** Pending Ishu written confirmation; frozen contract nonce-in-MAC row superseded here until contract owners amend.

## NW implementation notes (Phase A alignment)

- **Link paths:** NW uses `BILLING_BABA_API_BASE_URL` + `/integrations/nazdikwala/link/{preview,authorize,complete}` (Platform-HMAC). Legacy `BILLING_BABA_LINK_EXCHANGE_PATH` / `link/verify` removed from NW.
- **Outbound platform secret:** `BILLING_BABA_OUTBOUND_PLATFORM_SECRET` for NW→BB link signing (distinct from inbound `BILLING_BABA_INTEGRATION_PLATFORM_SECRET`).
- **NW-INT-003 addendum:** `link/complete` accepts `qr_payload` (`billingbaba://pairing/v1/...`) or `{ link_challenge_id, challenge_code }`.
- **Vendor preview:** `POST /v1/vendors/me/integrations/billing-baba/link/preview` retained for confirmation UX — product decision pending.
- **Order status:** Inbound BB `status_updated` cannot move NW orders backward from `DELIVERED` / terminal states; late `accepted`/`rejected` logged as `STALE_ORDER_STATUS`.
- **Preview schema:** Request/response for `link/preview` not fully confirmed; isolated in `BillingBabaApiClient.linkPreview`. **ASSUMPTION: not confirmed by Ishu.**
- **Reconnect:** `POST .../reconnect` returns `409` `RECONNECT_REQUIRES_RELINK` (no local credential restore). Re-link uses normal `link/complete` and preserves `integration_id` + entity mappings when BB returns the same id.
- **Disconnect (NW local):** Does not call BB (v5.3 deferred). Retains `integration_id` for re-link; ops note that BB may stay connected until BB owner disconnects there.
- **Outbox:** BB webhook HTTP 404/405/501 → retryable `PEER_NOT_READY` with long backoff; admin `POST .../outbox/requeue-peer-not-ready`.
- **Env:** Removed unused `BILLING_BABA_WEBHOOK_ENTITY_PATH`; movement default `webhooks/nazdikwala/movement`. Production rejects `BILLING_BABA_OUTBOUND_PLATFORM_SECRET` (use `INTEGRATION_PLATFORM_SECRET`).

## Action for contract owners

1. Amend `API_CONTRACTS.md` BB-INT-002 / BB-INT-003 IDs and paths when BB publishes final OpenAPI.
2. Add nonce and dual-credential semantics to HMAC + data model sections.
3. Confirm catalog field set against BB items API schema.

## NW Phase C/D implementation (env + semantics)

| Topic | Frozen contract | NW Phase C/D note |
|-------|-------------------|-------------------|
| Outbound webhook paths | BB routes not implemented | Env `BILLING_BABA_WEBHOOK_*_PATH` relative to `BILLING_BABA_API_BASE_URL`; **ASSUMPTION: not confirmed by Ishu Sir** |
| Order status push after create | Only `sync.order.marketplace_created` documented | NW re-sends same event type with updated `order_payload.order_status` on NW status changes |
| `BB_NOT_CONFIGURED` | Some docs use `BILLING_BABA_UNAVAILABLE` | NW uses `BB_NOT_CONFIGURED` when API base/paths unset (mock off) |

## Open assumptions (not confirmed by Ishu)

- HMAC test vector (`backend/tests/fixtures/hmac-test-vector.json`).
- Catalog API path/fields on BB (mock uses ASSUMPTION shapes).
- Outbound webhook paths and event payloads (`BILLING_BABA_WEBHOOK_*_PATH`).
- BB→NW Partner-HMAC on peer webhooks (NW-issued inbound credential at link).
- Order dedupe on changed status for outbound `sync.order.marketplace_created` re-sends.
- BB→NW signing / credential exchange beyond single `partner_secret` at `link/complete`.
- Initial provisioning of outbound platform secret in production (env vs DB seed).
- v5.3 peer lifecycle (deferred; see `AMENDMENT_v5.3_peer_lifecycle.md`).
