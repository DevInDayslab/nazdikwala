# Billing Baba × Nazdikwala — Implementation Status (Nazdikwala)

```yaml
status_document_version: "2026-11-10"
integration_contract_version: "2026-11-09.5"
nazdikwala_repo: nazdikwala
billing_baba_repo: billing-baba (sibling at ../Billing_baba/billing-baba)
```

**Purpose:** Single source of truth for **what is built in code** vs **what the frozen contract describes**, on the Nazdikwala side, with cross-reference to Billing Baba (`apps/api`).

**Canonical contracts (unchanged by this doc):**

| Document | Role |
|----------|------|
| [README](./README.md) | Decisions B1–B10, acceptance criteria |
| [API_CONTRACTS](./API_CONTRACTS.md) | Endpoint IDs, payloads |
| [DATA_MODELS](./DATA_MODELS.md) | Tables, enums |
| [NW_AUTH_CONFIG](./NW_AUTH_CONFIG.md) | Secrets and rotation |
| [PROPOSED_AMENDMENTS_BB_TEAM](./PROPOSED_AMENDMENTS_BB_TEAM.md) | Gaps until contract owners amend |
| [AMENDMENT_v5.3_pairing_ux](./AMENDMENT_v5.3_pairing_ux.md) | Pairing UX / preview |
| [AMENDMENT_v5.3_peer_lifecycle](./AMENDMENT_v5.3_peer_lifecycle.md) | Peer disconnect/reconnect (deferred) |

---

## 1. Executive summary

| Area | Nazdikwala | Billing Baba API |
|------|------------|------------------|
| **Pairing / link** | Implemented end-to-end (Platform-HMAC to BB) | Implemented (`/integrations/nazdikwala/link/*`, status, JWT disconnect on BB) |
| **Partner credentials** | DB + encrypt at link complete; inbound/outbound for HMAC | Issued at link complete; partner ping |
| **Product reconcile** | INITIAL_RECONCILE / MATCH phase; entity mappings API | **No** `GET .../catalog/items` in `apps/api/src` |
| **Inbound webhooks (BB → NW)** | `POST /v1/webhooks/billing-baba*` + Partner-HMAC | **No** outbound webhook worker to NW in repo |
| **Outbound webhooks (NW → BB)** | Outbox worker + env paths | **No** `POST /webhooks/nazdikwala*` handlers in repo |
| **Reservations** | NW-local atomic reservation API | No BB availability integration |
| **Orders** | Outbox `sync.order.marketplace_created`; ingest status + invoice events | Online order HTTP + inbound webhook **not in integration module** |
| **B1.1 pricing policy** | PATCH settings, pricing reconcile, ingest price apply rules | Settings JSON default on BB link; no full mirror API |
| **Vendor Flutter** | Full pairing UX (QR, code, preview, disconnect, reconnect) | — |
| **Vendor Web** | Optional `connect` with store id on onboarding only | — |

**Doc drift:** `README.md` still states `implementation_status: PROPOSED` and “connect/status stubs.” **Backend Phases A–D exist** (migrations `0031`–`0037`, seven integration test files). Treat **this file** plus **tests** as the implementation truth until `API_CONTRACTS.md` status labels are updated.

---

## 2. Architecture

### 2.1 Runtime wiring (Nazdikwala)

Service registration: `backend/src/services/index.ts`.

| Service | Class | Responsibility |
|---------|-------|----------------|
| Vendor facade | `BillingBabaService` (`services/billing-baba-integration.service.ts`) | `connect`, `getStatus`, `getLinkStatus`; decrypt outbound partner secret |
| Link + lifecycle | `BillingBabaIntegrationService` (`integrations/billing-baba-integration.service.ts`) | `linkPreview`, `linkComplete`, disconnect, reconnect, rotate (no public vendor route), `verifyPartnerRequest`, `partnerPing` |
| Reconcile | `IntegrationReconcileService` | Initial sync run, list/patch entity mappings, reconciliation status |
| Event ingest | `IntegrationEventIngestService` | Inbound `sync.product_item.*`, inventory events |
| Pricing | `IntegrationPricingService` | PATCH integration settings, `PRICE_POLICY_RECONCILE` |
| Availability | `IntegrationAvailabilityService` | Reservations create/release/consume (NW DB) |
| Orders | `IntegrationOrderBridgeService` | Order outbox payloads, BB order webhooks, `getOrderBillingBabaRef` |
| Outbox | `IntegrationOutboxService` | Background delivery to BB (orders + movement); started in `app.ts` |
| Maintenance | `IntegrationMaintenanceService` | Stale sync / outbox recovery hooks |

**On connect:** `billingBaba.setOnConnected` and `billingBabaIntegration.setOnConnected` → `integrationReconcile.scheduleInitialReconcile(integrationId)`.

**Orders:** `OrderService` calls `integrationOrder.onOrderChanged`, `persistOutboxForOrderTx`, `kickOutbox` when integration deps are wired.

### 2.2 HTTP clients

| Client | Auth | Targets |
|--------|------|---------|
| `BillingBabaApiClient` | Platform-HMAC (`billing-baba-platform-client.ts`) | `{BILLING_BABA_API_BASE_URL}/integrations/nazdikwala/link/{preview,authorize,complete}` |
| `bbFetch` / `billing-baba.client.ts` | Partner-HMAC | Relative paths on `BILLING_BABA_API` (catalog, webhooks) |
| `billing-baba-catalog.client.ts` | Partner-HMAC GET | `/integrations/nazdikwala/catalog/items` (live) or mock `/items` |
| `billing-baba-outbound.client.ts` | Partner-HMAC POST | `BILLING_BABA_WEBHOOK_*_PATH` env segments |

### 2.3 Route map (Nazdikwala)

**Prefix:** `/v1` (see `backend/src/app.ts`).

#### Vendor JWT (`v1.routes.ts`)

| Method | Path | Handler / service |
|--------|------|-------------------|
| POST | `/vendors/me/integrations/billing-baba/connect` | `BillingBabaService.connect` |
| GET | `/vendors/me/integrations/billing-baba` | `BillingBabaService.getStatus` |
| GET | `/vendors/me/integrations/billing-baba/status` | `BillingBabaService.getLinkStatus` |
| POST | `/vendors/me/integrations/billing-baba/link/preview` | `BillingBabaIntegrationService.linkPreview` (owner) |
| POST | `/vendors/me/integrations/billing-baba/link/complete` | `BillingBabaIntegrationService.linkComplete` (owner) |
| POST | `/vendors/me/integrations/billing-baba/disconnect` | `BillingBabaIntegrationService.disconnect` |
| POST | `/vendors/me/integrations/billing-baba/reconnect` | `BillingBabaIntegrationService.reconnect` |
| GET | `/vendors/me/integrations/billing-baba/reconciliation` | `IntegrationReconcileService.getReconciliationStatus` |
| GET | `/vendors/me/integrations/billing-baba/entity-mappings` | `IntegrationReconcileService.listEntityMappings` |
| PATCH | `/vendors/me/integrations/billing-baba/entity-mappings/:entityMappingId` | `IntegrationReconcileService.patchEntityMapping` |
| PATCH | `/vendors/me/integrations/billing-baba/settings` | `IntegrationPricingService.patchSettings` |
| POST | `/vendors/me/integrations/billing-baba/pricing/reconcile` | `IntegrationPricingService.triggerPriceReconcile` |
| POST | `/vendors/me/integrations/billing-baba/reservations` | `IntegrationAvailabilityService.createReservation` |
| POST | `/vendors/me/integrations/billing-baba/reservations/:id/release` | `releaseReservation` |
| POST | `/vendors/me/integrations/billing-baba/reservations/:id/consume` | `consumeReservation` |
| GET | `/vendors/me/orders/:orderId/billing-baba` | `IntegrationOrderBridgeService.getOrderBillingBabaRef` |

**Not exposed on vendor JWT:** `BillingBabaIntegrationService.rotateCredentials` (contract NW-INT-012).

#### Integration / admin (`billing-baba-integration.routes.ts`)

| Method | Path | Auth |
|--------|------|------|
| POST | `/integrations/billing-baba/platform/ping` | Platform-HMAC |
| POST | `/integrations/billing-baba/platform-secret/inbound/rotate` | ADMIN JWT |
| POST | `/integrations/billing-baba/platform-secret/outbound/rotate` | ADMIN JWT |
| POST | `/integrations/billing-baba/partner/ping` | Partner-HMAC |

#### Inbound from Billing Baba (`admin.routes.ts`)

| Method | Path | PreHandler | Processor |
|--------|------|------------|-----------|
| POST | `/webhooks/billing-baba` | Partner-HMAC (`middleware/partner-hmac.ts`) | `IntegrationEventIngestService.ingestBillingBabaEvent` |
| POST | `/webhooks/billing-baba/catalog` | Same | Same (alias path) |
| POST | `/webhooks/billing-baba/orders` | Same | `IntegrationOrderBridgeService.ingestOrderWebhook` |
| POST | `/webhooks/billing-baba/_self-check` | Same | Non-production only |

### 2.4 Billing Baba route map (sibling repo)

File: `billing-baba/apps/api/src/modules/integrations/nazdikwala/nazdikwala-integration.routes.ts`

Mounted under API prefix + `/integrations/nazdikwala`:

| Method | Path | Auth |
|--------|------|------|
| POST | `/link/initiate` | BB user JWT + business owner/manager |
| POST | `/link/preview` | Platform-HMAC (NW) |
| POST | `/link/authorize` | Platform-HMAC |
| POST | `/link/complete` | Platform-HMAC |
| GET | `/status` | BB user JWT + business |
| POST | `/disconnect` | BB user JWT |
| POST | `/credentials/rotate` | BB user JWT |
| POST | `/platform-secret/rotate` | BB user JWT |
| POST | `/reconnect` | BB user JWT |
| POST | `/partner/ping` | Partner-HMAC |

**Not found in BB `apps/api/src`:** catalog items, availability, entity-mappings mirror, webhooks/nazdikwala, integration events list, reconciliation GET on BB side.

### 2.5 Link sequence (implemented)

```mermaid
sequenceDiagram
  participant BBApp as Billing Baba (owner)
  participant BBAPI as BB API
  participant NWApp as Vendor Flutter
  participant NWAPI as NW API

  BBApp->>BBAPI: POST link/initiate (JWT)
  BBAPI-->>BBApp: link_challenge_id, code, qr_payload

  NWApp->>NWAPI: POST link/preview
  NWAPI->>BBAPI: POST link/preview (Platform-HMAC)
  BBAPI-->>NWAPI: business display name, expires_at
  NWAPI-->>NWApp: preview DTO

  NWApp->>NWAPI: POST link/complete (idempotency_key)
  NWAPI->>BBAPI: POST link/authorize (Platform-HMAC)
  BBAPI-->>NWAPI: authorization_code, integration_id
  NWAPI->>BBAPI: POST link/complete (Platform-HMAC)
  BBAPI-->>NWAPI: CONNECTED, partner_secret (optional)
  NWAPI->>NWAPI: store creds, status CONNECTED
  NWAPI->>NWAPI: scheduleInitialReconcile
```

**QR format (NW):** `billingbaba://pairing/v1/{base64url_token}` — parsed in `backend/src/utils/parse-pairing-qr.ts` and Flutter `billing_baba_pairing_parser.dart`.

**Idempotency:** Link complete uses scope `nw_link_complete`; per-step keys stored in `vendor_integrations.settings.linkStepKeys`.

---

## 3. Authentication

### 3.1 Platform-HMAC (NW ↔ BB link calls)

| Direction | NW verifies | NW signs |
|-----------|-------------|----------|
| BB ↔ NW | `INTEGRATION_PLATFORM_SECRET` (identical on both apps) | Optional DB rows for rotation grace |

Modules: `backend/src/integrations/platform-hmac.ts`, `platform-hmac.middleware.ts`, `billing-baba-platform-client.ts`.

BB mirror: `NAZDIKWALA_INTEGRATION_PLATFORM_SECRET` — see `billing-baba/docs/integrations/BB_AUTH_IMPLEMENTATION.md`.

### 3.2 Partner-HMAC (webhooks + catalog + outbound)

**Canonical NW implementation:** `backend/src/utils/partner-hmac.ts`

| Topic | Implemented behavior | Frozen contract note |
|-------|----------------------|----------------------|
| Payload signed | `{unix_seconds}.{raw_utf8_body}` | Amendment: nonce **not** in MAC — [PROPOSED_AMENDMENTS_BB_TEAM](./PROPOSED_AMENDMENTS_BB_TEAM.md) |
| Secret encoding | UTF-8 string, not base64-decoded secret bytes | Pending Ishu confirmation |
| Headers | `X-Integration-Timestamp`, `X-Integration-Signature`, `X-Integration-Nonce`, `X-Integration-Integration-Id` | Legacy `x-nazdikwala-signature` accepted on verify |
| Nonce replay | `integration_request_nonces` | Per integration |

**Two verify paths on NW:**

1. **Inbound webhooks:** `middleware/partner-hmac.ts` — loads secrets from `vendor_integrations` inbound columns + rotation grace.
2. **BB → NW partner ping:** `integrations/partner-hmac.middleware.ts` — uses `BillingBabaIntegrationService.loadPartnerSecrets`.

Test vector: `backend/tests/fixtures/hmac-test-vector.json`.

### 3.3 Credential storage (NW)

| Artifact | Table / column |
|----------|----------------|
| Platform secrets | `integration_platform_secrets` (migrations 0036, 0037) |
| Partner secrets | `integration_partner_credentials` + encrypted fields on `vendor_integrations` |
| Encryption keys | `INTEGRATION_CREDENTIALS_KEY` (partner at rest), `INTEGRATION_SECRET_ENCRYPTION_KEY` (integration config module) |

Rotation grace: `INTEGRATION_OPERATIONAL_DEFAULTS.credentialRotationGraceHours` = 24.

---

## 4. Contract ID — full implementation matrix

**Legend**

| Symbol | Meaning |
|--------|---------|
| ✅ | Implemented in Nazdikwala backend with route or worker |
| ✅ BB | Implemented on Billing Baba API |
| ⚠️ | Partial / local-only / mock-dependent |
| ❌ | Not implemented |
| 📄 | Documented only |
| 🚫 | BLOCKED / DEFERRED by contract |

### 4.1 Linking and health

| ID | Endpoint | NW | BB | Notes |
|----|----------|----|----|-------|
| NW-INT-001 | POST `.../connect` | ⚠️ | — | Intentional pre-link: `PENDING`, message points to `link/complete` |
| NW-INT-002 | GET `.../billing-baba` | ✅ | — | |
| NW-INT-002b | GET `.../status` | ✅ | — | `link_health` |
| NW-INT-002c | PATCH `.../settings` | ✅ | 📄 | BB `PATCH .../nazdikwala/settings` not in BB routes |
| NW-INT-003a | POST `.../link/preview` | ✅ | ✅ BB | v5.3 pairing UX |
| NW-INT-003 | POST `.../link/complete` | ✅ | ✅ BB | Also accepts `qr_payload` |
| BB-INT-001 | POST `.../link/initiate` | — | ✅ BB | JWT |
| BB-INT-001b | POST `.../link/authorize` | — | ✅ BB | Platform-HMAC |
| BB-INT-002 | POST `.../link/complete` | — | ✅ BB | Platform-HMAC |
| BB-INT-003 | GET `.../status` | — | ✅ BB | Contract once said PROPOSED; code exists |

### 4.2 Lifecycle

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| NW-INT-011 | disconnect | ✅ | ✅ BB | JWT disconnect + Platform-HMAC `platform/disconnect`; notifies BB best-effort |
| BB-INT-011 | disconnect | ✅ BB | ✅ BB | JWT + `platform/disconnect`; notifies NW; idempotent; status reconciles via `platform/link-state` |
| NW-INT-012 | credentials/rotate | ⚠️ | ✅ BB | NW **service only**; no vendor HTTP route |
| SYNC-070 | reconnect | ✅ | ✅ BB | `RECONNECT_REQUIRES_RELINK`; re-link via `link/complete` |
| — | platform-secret rotate | ✅ | ✅ BB | Admin / BB owner |

### 4.3 Catalog and product links

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| BB-INT-020 | GET catalog/items | ⚠️ | ❌ | NW + mock use `/integrations/nazdikwala/catalog/items` |
| NW-INT-020 | products/import | ❌ | — | Superseded by SYNC-001 in contract |
| NW-INT-021 | product-links GET | ❌ | — | Use entity-mappings instead |
| NW-INT-022 | product-links PATCH | ❌ | — | Use SYNC-004 |
| BB-INT-023 | catalog webhook | ⚠️ | ❌ | NW ingests via same handler as SYNC-010 on `/catalog` path |
| SYNC-001 | initial reconcile | ⚠️ | ❌ | MATCH only; no progress webhooks to BB |

### 4.4 Entity sync and mappings

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| SYNC-002 | GET reconciliation | ✅ | ❌ | No BB mirror route |
| SYNC-003 | GET entity-mappings | ✅ | ❌ | |
| SYNC-004 | PATCH entity-mappings | ✅ | ❌ | Pricing override in metadata |
| SYNC-010 | POST webhooks/billing-baba | ✅ | ❌ | BB must emit |
| SYNC-011 | GET sync/cursor | ❌ | ❌ | |
| SYNC-020 | sync.product_item.* | ⚠️ | ❌ | Ingest in NW; emitter on BB missing |
| SYNC-021 | POST pricing/reconcile | ✅ | — | |
| SYNC-040 | media | ❌ | ❌ | B6 HYBRID not built |
| SYNC-060 | conflicts API | ❌ | ❌ | CONFLICT status in mappings only |

### 4.5 Inventory and reservations

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| BB-INT-030 | GET availability | ❌ | ❌ | |
| NW-INT-030 | POST reservations | ✅ | — | NW DB; no BB stock read |
| NW-INT-031 | release | ✅ | — | |
| NW-INT-032 | consume | ✅ | — | |
| SYNC-030 | movement / availability events | ⚠️ | ❌ | Ingest partial; outbox movement ⚠️ |

### 4.6 Orders and invoices

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| NW-INT-040 | NW → BB order webhook | ⚠️ | ❌ | Outbox; env path assumption |
| BB-INT-040 | GET online-orders | ❌ | ❌ | |
| BB-INT-041 | PATCH online-orders | ❌ | ❌ | B8 manual accept |
| BB-INT-042 | BB → NW orders webhook | ⚠️ | ❌ | NW ingest ✅; BB sender missing |
| NW-INT-043 | GET order billing-baba ref | ✅ | — | |
| NW-INT-044 | PATCH order billing-baba | ⚠️ | — | `patchOrderBillingBabaInternal` only (tests) |
| SYNC-050 | invoice ref | ⚠️ | — | `sync.invoice.created` handled in ingest |

### 4.7 Payments and settlement

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| NW-INT-050 | payment_reference in payload | ⚠️ | — | Included in order outbox payload |
| NW-INT-051 | settlement | 🚫 | 🚫 | Phase 2 |

### 4.8 Events and ops

| ID | Behavior | NW | BB | Notes |
|----|----------|----|----|-------|
| NW-INT-060 | GET events | ❌ | — | `integration_events` table exists |
| NW-INT-061 | POST events retry | ❌ | — | |
| BB-INT-060 | GET events | — | ❌ | |

### 4.9 Decision register (contract) vs code

| ID | Contract status | In code |
|----|-----------------|---------|
| B1 / B1.1 | RESOLVED / DOCUMENTED | Partial: settings, ingest price rules, reconcile metadata |
| B2 | RESOLVED | PRODUCT_ITEM mappings in reconcile |
| B3 | RESOLVED | Availability ingest fields; no BB aggregate API |
| B4 | RESOLVED | `item_units` in mapping metadata when BB item present |
| B5 | DEFERRED | No category sync |
| B6 | RESOLVED | Not implemented |
| B7 | RESOLVED | Finalize blocking not end-to-end without BB orders |
| B8 | RESOLVED | Manual accept on BB not wired |
| B9 | RESOLVED | PARTY phase not in reconcile worker |
| B10 | RESOLVED | Assumes BB webhook after server commit — no BB worker |

---

## 5. Data model (Nazdikwala)

### 5.1 Migrations

| File | Contents |
|------|----------|
| `0031_vendor_integrations_phase_a.sql` | `vendor_integrations` provider `BILLING_BABA` |
| `0032_integration_phase_b.sql` | `integration_entity_mappings`, sync runs, checkpoints, enums |
| `0033_integration_partner_credentials.sql` | Partner credential rows (superseded/merged in 0037) |
| `0034_integration_phase_c.sql` | `integration_events`, `integration_outbound_deliveries`, `integration_marketplace_reservations` |
| `0035_integration_phase_d.sql` | Order id on mappings, reservation movement timestamps |
| `0036_integration_platform_secrets.sql` | Platform secret rotation |
| `0037_billing_baba_integration_auth.sql` | `integration_id`, `billing_baba_business_id`, settings JSONB, audit, idempotency, nonces |

### 5.2 Schema modules

| File | Tables |
|------|--------|
| `backend/src/db/schema/platform.ts` | `vendor_integrations` |
| `backend/src/db/schema/integration-billing-baba.ts` | Partner creds, nonces, audit |
| `backend/src/db/schema/integration-platform.ts` | Platform secrets |
| `backend/src/db/schema/integration.js` | Events, outbox, mappings, sync runs, reservations |

### 5.3 Key enums (NW)

- `integration_entity_type`: `PRODUCT_ITEM`, `ORDER`, `INVOICE_REF`, `MEDIA_ASSET`, `PARTY_CUSTOMER`
- `integration_mapping_status`: `PENDING`, `ACTIVE`, `UNMAPPED`, `CONFLICT`, `DISABLED`, `ARCHIVED`
- `integration_sync_run_type`: `INITIAL_RECONCILE`, `RECONNECT`, `PRICE_POLICY_RECONCILE`
- `integration_reconcile_phase`: `MATCH`, `MEDIA`, `PARTY` — **worker only runs MATCH today**
- `integration_outbound_kind`: `MOVEMENT_INTENT`, `ORDER_WEBHOOK`

### 5.4 Billing Baba (reference)

Migrations `0076_nazdikwala_integration_auth`, `0077_integration_platform_secrets`, `0078_integration_link_challenge_code_lookup`.

Tables: `business_integrations`, link challenges, platform secrets — see BB `DATA_MODELS.md`.

---

## 6. Domain behavior (implemented detail)

### 6.1 Reconcile (`IntegrationReconcileService`)

**Trigger:** `CONNECTED` + `scheduleInitialReconcile`.

**Steps:**

1. Create `integration_sync_runs` with `run_type=INITIAL_RECONCILE`, `phase=MATCH`.
2. Paginate BB catalog via `billingBabaListCatalogItems` (or mock).
3. Paginate NW vendor products; match barcode/SKU (`integration-mapping.service.ts`).
4. Upsert `integration_entity_mappings` with `match_method`, pricing metadata (`buildPricingMetadata`).
5. On ambiguous duplicate BB item → `CONFLICT` / `REJECTED_AMBIGUOUS`.
6. Checkpoint: `bbCatalogCursor`, `nwProductCursor`, `bbItemsIndexed`.

**Not implemented:** MEDIA and PARTY phases despite enum; `resumeRun` exists but not wired to HTTP/cron.

**ponytail comment:** Full BB catalog held in memory for MATCH — see `integration-mapping.service.ts`.

### 6.2 Event ingest (`IntegrationEventIngestService`)

| Event prefix / type | Action |
|---------------------|--------|
| `sync.product_item.*` | Apply listing price when `effective_marketplace_pricing_source=BILLING_BABA`; echo/stale revision handling |
| `sync.inventory.availability` | Update derived availability on mapping/product |
| `sync.inventory.movement_recorded` | Ack / light touch |
| Other | Mark APPLIED |

Dedup: `(integration_id, event_id)`; `echo_suppress_key` → `SKIPPED_ECHO`.

### 6.3 Order bridge

**Outbound (NW → BB):**

- Builds payload with `sync.order.marketplace_created`, line `billing_baba_item_id` from ACTIVE mappings.
- Re-sends on NW status changes (same event type, updated `order_status`) — see [PROPOSED_AMENDMENTS_BB_TEAM](./PROPOSED_AMENDMENTS_BB_TEAM.md).
- Payment reference block: warns BB not to double-capture Razorpay.

**Inbound (BB → NW):**

| `event_type` | Behavior |
|--------------|----------|
| `billing_baba.online_order.status_updated` | Map `accepted` → `CONFIRMED`, `rejected` → `REJECTED`; guard terminal states → `STALE_ORDER_STATUS` |
| `sync.invoice.created` | Insert `INVOICE_REF` mapping; enqueue movement intent; consume reservations |

### 6.4 Reservations

NW-only marketplace holds until consume/release; does not call BB godown APIs. Requires ACTIVE product mapping.

### 6.5 Disconnect / reconnect (NW)

| Action | NW DB | BB call |
|--------|-------|---------|
| disconnect | Revoke creds, `DISCONNECTED`; retains `integration_id`; `POST .../platform/disconnect` for BB-initiated peer disconnect | **Platform-HMAC to BB** on vendor JWT disconnect |
| reconnect | New partner secret, `CONNECTED` | **None** |

Risk: BB may still show CONNECTED until operator uses BB disconnect — document for ops.

### 6.6 Errors and codes (common)

| Code | When |
|------|------|
| `BB_NOT_CONFIGURED` | Live mode: missing `BILLING_BABA_API` or webhook path |
| `BILLING_BABA_UNAVAILABLE` | Mock / peer 503 |
| `INTEGRATION_ALREADY_LINKED` | connect or link while CONNECTED |
| `INTEGRATION_SIGNATURE_INVALID` | Partner HMAC failure |
| `UNMAPPED_PRODUCT` / `UNMAPPED_ORDER_LINE` | Reservation or contract B7 scenarios |
| `STALE_ORDER_STATUS` | BB status webhook after NW terminal state |

---

## 7. Clients

### 7.1 Vendor Flutter (`apps/vendor-app`)

| Feature | Path | APIs used |
|---------|------|-----------|
| Integration screen | `lib/features/integrations/billing_baba/presentation/` | status, preview, complete, disconnect, reconnect |
| QR scanner | `billing_baba_qr_scanner_screen.dart` | pairing v1 URL |
| Parser tests | `test/billing_baba_pairing_parser_test.dart` | |
| Onboarding card | `catalog_setup_screen.dart` | navigates to integration screen |
| Store menu | `store_screen.dart` | `StoreMenuItem.integrationsBillingBaba` |

**Not in Flutter:** entity mapping UI, pricing source settings, reservations, order BB ref screen.

### 7.2 Vendor Web (`apps/vendor-web`)

| Feature | Path |
|---------|------|
| `connectBillingBaba` | `src/lib/vendor-api.ts` |
| Onboarding optional store id | `src/features/onboarding/onboarding-wizard.tsx` |

No preview/QR/link-complete flow on web.

### 7.3 Admin panel

`apps/admin-panel` — settings mention integrations only; no BB secret rotation UI (API exists for ADMIN JWT).

### 7.4 Customer app

No Billing Baba surfaces.

---

## 8. Configuration

### 8.1 Environment variables (Nazdikwala)

From `backend/.env.example` and `integration.config.ts`:

| Variable | Required for integration module | Purpose |
|----------|----------------------------------|---------|
| `INTEGRATION_SECRET_ENCRYPTION_KEY` | Yes (base64 32 bytes) | Integration config crypto |
| `BILLING_BABA_INTEGRATION_PLATFORM_SECRET` | Yes | Verify BB→NW Platform-HMAC |
| `BILLING_BABA_API_BASE_URL` | Yes | NW→BB link client base |
| `BILLING_BABA_OUTBOUND_PLATFORM_SECRET` | Dev bootstrap | NW→BB Platform-HMAC if DB outbound empty |
| `BILLING_BABA_API` | Live catalog/outbox | Used by `bbFetch` (may equal base URL) |
| `BILLING_BABA_FETCH_MOCK` | Dev/test | `1` → `installBillingBabaFetchMock` |
| `BILLING_BABA_WEBHOOK_ORDERS_PATH` | Live outbox | Default `webhooks/nazdikwala/orders` |
| `BILLING_BABA_WEBHOOK_MOVEMENT_PATH` | Live outbox | Default `webhooks/nazdikwala/movement` |
| `INTEGRATION_OUTBOX_PEER_NOT_READY_*` | Outbox | Long backoff when BB webhooks 404 |
| `INTEGRATION_CREDENTIALS_KEY` | Partner secrets | Encrypt inbound/outbound partner material |
| `INTEGRATION_SYNC_STALE_MS` | Worker | 900000 default |
| `INTEGRATION_OUTBOX_POLL_MS` | Worker | 5000 default |
| `INTEGRATION_ORDER_OUTBOX_GRACE_MS` | Maintenance | 120000 default |
| `INTEGRATION_OUTBOX_BACKOFF_MAX_MS` | Outbox | 60000 default |
| `INTEGRATION_NONCE_CLEANUP_MARGIN_SEC` | Nonce store | 60 default |

If `loadIntegrationConfig` returns null, `BillingBabaIntegrationService` is not constructed; link routes that need it return 503.

### 8.2 E2E acceptance

`backend/tests/billing-baba-bilateral.acceptance.test.ts`:

| Env | Purpose |
|-----|---------|
| `REQUIRE_INTEGRATION_ACCEPTANCE=1` | Force run |
| `BILLING_BABA_E2E_URL` | BB API base |
| `NAZDIKWALA_E2E_URL` | NW API base |
| `NAZDIKWALA_E2E_VENDOR_JWT` | Vendor bearer |
| `BB_E2E_OWNER_TOKEN`, `BB_E2E_BUSINESS_ID` | BB initiate flow |

---

## 9. Tests (Nazdikwala backend)

| File | Phase | Covers |
|------|-------|--------|
| `billing-baba-integration.test.ts` | A | Link, QR payload, partner self-check webhook |
| `billing-baba-reconcile.test.ts` | B | Mappings, catalog mock failures |
| `billing-baba-phase-c.test.ts` | C | Entity webhooks, pricing, reservations |
| `billing-baba-phase-d.test.ts` | D | Orders, HMAC, replay, authz |
| `billing-baba-platform-auth.test.ts` | Auth | Platform secret rotation |
| `billing-baba-integration-idempotency.test.ts` | A | Idempotency keys |
| `billing-baba-bilateral.acceptance.test.ts` | E2E | Optional live BB |

Helpers: `backend/tests/helpers/billing-baba-mock.ts`, `backend/src/mocks/billing-baba-fetch-mock.ts`.

**Billing Baba:** `apps/api/tests/integration/nazdikwala-integration-auth.integration.test.ts`, `nazdikwala-bilateral.acceptance.test.ts`.

---

## 10. Mock layer (development)

When `BILLING_BABA_FETCH_MOCK=1`:

| Simulated endpoint | Mock path | Notes |
|--------------------|-----------|-------|
| Link preview/authorize/complete | Under `BILLING_BABA_API` | In-memory challenges |
| Catalog GET | `/items?...` | Not frozen `/integrations/nazdikwala/catalog/items` path |
| Outbound webhooks | Records body in `getRecordedWebhooks()` | Can force 503 via `setBillingBabaWebhookFailCode` |

---

## 11. Lifecycle scenarios (contract vs NW code)

| Scenario | Contract expectation | NW implementation |
|----------|----------------------|-------------------|
| Duplicate order webhook | BB dedupe | Outbox uses idempotency keys; BB side not present |
| Unmapped line on finalize | 422 on BB | Not reachable without BB-INT-041 |
| Invoice created, NW webhook down | BB retries | NW table `integration_events`; no vendor retry API |
| NW cancel before accept | Release reservations | Order bridge releases on reject path |
| Disconnect | Reject events `INTEGRATION_DISCONNECTED` | Partner verify checks `CONNECTED` |
| Reconnect | DIFF reconcile | Local reconnect only; no automatic `RECONNECT` sync run type from HTTP |
| BB offline mutation | B10 server commit then webhook | No BB emitter |

---

## 12. Open assumptions and amendments

See [PROPOSED_AMENDMENTS_BB_TEAM.md](./PROPOSED_AMENDMENTS_BB_TEAM.md) for:

- HMAC test vector and nonce semantics
- Catalog field list on BB
- Outbound webhook paths
- Order status re-send semantics
- Dual credential provisioning at link
- Contract ID BB-INT-002 vs BB-INT-003 numbering

Pairing: [AMENDMENT_v5.3_pairing_ux.md](./AMENDMENT_v5.3_pairing_ux.md) — code complete; production requires BB migration `0078`.

Peer lifecycle: [AMENDMENT_v5.3_peer_lifecycle.md](./AMENDMENT_v5.3_peer_lifecycle.md) — **do not** add NW→BB disconnect until accepted.

---

## 13. Go-live checklist

### Billing Baba team

1. Ship `GET /api/v1/integrations/nazdikwala/catalog/items` matching `BbCatalogItem` in `billing-baba-catalog.client.ts`.
2. Ship `POST /api/v1/webhooks/nazdikwala` (+ orders) with Partner-HMAC verification matching NW `partner-hmac.ts`.
3. Emit `sync.product_item.updated` (and inventory events) post server commit (B10).
4. Implement online order create from NW webhook + operator accept/finalize (B7–B8).
5. Confirm HMAC and webhook paths with NW team; update frozen `API_CONTRACTS.md`.

### Nazdikwala team

1. Disable `BILLING_BABA_FETCH_MOCK` in staging; configure real secrets (platform inbound/outbound, partner at link).
2. Align `BILLING_BABA_WEBHOOK_*_PATH` with BB deployed routes.
3. Expose `POST .../credentials/rotate` if vendors must rotate without admin.
4. Build vendor UI for entity mappings and B1.1 pricing (or defer with ops process).
5. Implement MEDIA/PARTY reconcile or narrow contract to MATCH-only.
6. Optional: peer disconnect/reconnect calls after v5.3 lifecycle amendment acceptance.
7. Update `README.md` / `API_CONTRACTS.md` status labels to match this document.

---

## 14. Source file index (Nazdikwala)

### Backend — routes

- `backend/src/routes/v1.routes.ts` — vendor integration routes
- `backend/src/routes/billing-baba-integration.routes.ts` — platform/partner admin
- `backend/src/routes/admin.routes.ts` — inbound webhooks

### Backend — integration core

- `backend/src/integrations/billing-baba-integration.service.ts`
- `backend/src/integrations/billing-baba-integration.repository.ts`
- `backend/src/integrations/billing-baba-api-client.ts`
- `backend/src/integrations/billing-baba-platform-client.ts`
- `backend/src/integrations/billing-baba-link-errors.ts`
- `backend/src/integrations/platform-secret.service.ts`
- `backend/src/integrations/platform-hmac.middleware.ts`
- `backend/src/integrations/partner-hmac.middleware.ts`
- `backend/src/integrations/integration-idempotency.service.ts`
- `backend/src/integrations/integration-partner-crypto.ts`
- `backend/src/integrations/integration-audit.service.ts`
- `backend/src/integrations/integration-state-machine.ts`

### Backend — services

- `backend/src/services/billing-baba-integration.service.ts` (`BillingBabaService`)
- `backend/src/services/integration-reconcile.service.ts`
- `backend/src/services/integration-event-ingest.service.ts`
- `backend/src/services/integration-pricing.service.ts`
- `backend/src/services/integration-availability.service.ts`
- `backend/src/services/integration-order-bridge.service.ts`
- `backend/src/services/integration-outbox.service.ts`
- `backend/src/services/integration-maintenance.service.ts`
- `backend/src/services/integration-mapping.service.ts`

### Backend — clients and utils

- `backend/src/clients/billing-baba.client.ts`
- `backend/src/clients/billing-baba-catalog.client.ts`
- `backend/src/clients/billing-baba-outbound.client.ts`
- `backend/src/utils/partner-hmac.ts`
- `backend/src/utils/parse-pairing-qr.ts`
- `backend/src/validators/billing-baba-integration.ts`
- `backend/src/mocks/billing-baba-fetch-mock.ts`
- `backend/src/config/integration.config.ts`

### Backend — wiring

- `backend/src/services/index.ts`
- `backend/src/services/order.service.ts` (integration hooks)
- `backend/src/app.ts` (route registration, outbox worker)

### Apps

- `apps/vendor-app/lib/features/integrations/billing_baba/**`
- `apps/vendor-web/src/lib/vendor-api.ts`
- `apps/vendor-web/src/features/onboarding/onboarding-wizard.tsx`

### Docs

- `docs/integrations/*` (this file)

### Billing Baba (sibling) — primary paths

- `apps/api/src/modules/integrations/nazdikwala/*`
- `apps/api/tests/integration/nazdikwala-*.test.ts`
- `docs/integrations/*` (mirror contracts)

---

## 15. Maintenance

When implementation changes:

1. Update this file (status matrix and route tables).
2. Update [PROPOSED_AMENDMENTS_BB_TEAM](./PROPOSED_AMENDMENTS_BB_TEAM.md) if behavior diverges from frozen contract.
3. Refresh contract status in [API_CONTRACTS](./API_CONTRACTS.md) when BB/NW owners agree.
4. Run `graphify update .` after backend code changes (project rule).

---

*Generated from repository analysis 2026-11-10. For questions on commercial settlement or Phase 2 scope, see README blocked items.*
