# Billing Baba × Nazdikwala — Bilateral Integration Analysis

```yaml
document_version: "2026-11-14-r2"
purpose: Standalone reference for humans and LLMs — no code changes implied
integration_contract_version: "2026-11-09.5"
contract_amendments: ["2026-11-09.5.2", "2026-11-09.5.3 (pairing UX, peer lifecycle deferred)"]
contract_freeze_status: FROZEN
nazdikwala_repo_path: "c:/Users/saksh/Desktop/Office/Nazdik Wala/nazdikwala"
billing_baba_repo_path: "c:/Users/saksh/Desktop/Office/Billing_baba/billing-baba"
```

## How to read this document

| Section | Use when you need… |
|---------|-------------------|
| [1. Executive summary](#1-executive-summary) | One-screen status and who owns the next work |
| [2. Products and boundaries](#2-products-and-boundaries) | What each system is for (not integration-only) |
| [3. Frozen contract](#3-frozen-contract-shared-intent) | Decisions B1–B10 and mirrored docs |
| [4. Implementation by system](#4-implementation-by-system) | Code that exists today |
| [5. Database alignment](#5-database-alignment) | Tables, enums, what matches, what is missing |
| [6. Domain entity mapping](#6-domain-entity-mapping) | NW `vendor` ↔ BB `business`, product ↔ item, etc. |
| [7. Runtime flows](#7-runtime-flows) | Pairing, reconcile, webhooks, orders |
| [8. Clients and UX](#8-clients-and-ux) | Flutter / Web surfaces |
| [9. Configuration and tests](#9-configuration-and-tests) | Env vars, mocks, acceptance harness |
| [10. Gaps and forward direction](#10-gaps-and-forward-direction) | Prioritized integration roadmap |
| [13. Manual test playbook](#13-manual-test-playbook-what-you-can-verify-today) | What to test with both apps running |
| [11. File index](#11-file-index-for-automated-exploration) | Grep/graphify starting points |
| [12. Related docs](#12-related-docs-do-not-treat-as-implementation-truth-alone) | Contract vs status |

**Implementation truth on Nazdikwala:** Prefer `docs/integrations/IMPLEMENTATION_STATUS.md` plus backend tests over stale `README.md` labels (`implementation_status: PROPOSED`).

**Implementation truth on Billing Baba:** Prefer `docs/integrations/BB_AUTH_IMPLEMENTATION.md`, `INTEGRATION_AUTH_IMPLEMENTATION_REPORT.md`, and `apps/api/tests/integration/nazdikwala-*` over the integration README headline (“Catalog/sync/events **PROPOSED**”).

---

## 1. Executive summary

### 1.1 What integration is meant to do

One **Billing Baba business** (`businesses.id`) pairs with one **Nazdikwala vendor** (`vendors.id`). After pairing:

- Catalog identity is linked via `PRODUCT_ITEM` mappings (BB `items.id` ↔ NW `products.id`).
- BB owns stock ledger, godowns, invoices, and canonical item pricing for GST.
- NW owns marketplace listing, orders, payments (Razorpay), delivery, and platform fees.
- Events move catalog, availability, orders, and invoice references across the boundary with Partner-HMAC webhooks and idempotent workers.

### 1.2 What is actually built (high level)

**Verdict (2026-11-14 code inspection):** Pairing and the **core bilateral loop** (catalog pull, order outbox, BB accept/finalize, BB→NW status/invoice/price/availability webhooks) are **implemented in both repos**. End-to-end production readiness still requires **real env wiring**, **bilateral acceptance**, and several **P2/P3 contract items** (availability GET, full B10 emitters, media/party, peer lifecycle).

| Layer | Nazdikwala | Billing Baba |
|-------|------------|--------------|
| **Pairing / OAuth-like link** | ✅ Full (Platform-HMAC, preview, QR, complete) | ✅ Full (initiate, preview, authorize, complete) |
| **Lifecycle (JWT)** | ✅ disconnect, reconnect, status, **credentials/rotate** (vendor route) | ✅ disconnect, rotate creds, reconnect, resync (vendor display refresh) |
| **Partner credentials** | ✅ Encrypted at rest; inbound/outbound HMAC | ✅ Issued at link complete |
| **Catalog reconcile** | ✅ INITIAL_RECONCILE / MATCH; entity-mappings API | ✅ `GET .../integrations/nazdikwala/catalog/items` (Partner-HMAC) |
| **Inbound webhooks (BB → NW)** | ✅ Handlers + ingest services | ✅ `postNazdikwalaPartnerWebhook` → `/v1/webhooks/billing-baba` (+ `/orders`) |
| **Outbound webhooks (NW → BB)** | ✅ Outbox worker | ✅ `POST /webhooks/nazdikwala/orders` and `/movement` (Partner-HMAC) |
| **Reservations** | ✅ NW-local `integration_marketplace_reservations` | ✅ `GET .../availability` + availability webhooks (B10 still partial on all stock paths) |
| **Orders bridge** | ✅ Outbox + inbound status/invoice ingest | ✅ Inbound order webhook + `GET/PATCH .../online-orders` + Flutter accept/reject/finalize UI |
| **B1.1 pricing policy** | ✅ PATCH settings, price reconcile, ingest rules | ⚠️ Default in link settings JSON; no `PATCH .../settings` mirror API |
| **Vendor UI** | ✅ Flutter pairing; **vendor-web** full dashboard (pair, rotate, ping, resync) | ✅ Flutter integration + **online orders** screen |
| **Core POS / marketplace** | ✅ Full marketplace stack | ✅ Offline-first POS, inventory, sales docs |

### 1.3 Asymmetry in one sentence

**Nazdikwala still owns mapping/reconcile/outbox schema and most integration HTTP for vendors; Billing Baba now implements the peer APIs Nazdikwala's workers call, but inventory/catalog **push** from BB is **narrow** (sale_price updates + availability after NW movement/emit paths), not full B10 on every stock mutation.**

### 1.4 Recommended direction (summary)

1. **Both:** Run staging with mirrored platform secrets, `BILLING_BABA_API_BASE_URL` = BB base, `NAZDIKWALA_API_BASE_URL` on BB; green `REQUIRE_INTEGRATION_ACCEPTANCE=1`.
2. **Billing Baba:** Broaden B10 emitters (stock movements, new items), optional `GET .../availability`, `PATCH .../settings` for B1.1 parity.
3. **Nazdikwala:** Vendor UI for entity mappings / pricing (or admin API-only ops); refresh `docs/integrations/IMPLEMENTATION_STATUS.md` and contract status labels.
4. **Both:** v5.3 peer lifecycle only after amendment acceptance; settlement remains Phase 2 BLOCKED.

---

## 2. Products and boundaries

### 2.1 Nazdikwala (marketplace)

| Component | Stack | Role |
|-----------|-------|------|
| Customer Flutter app | Flutter | Browse, order, pay, track delivery |
| Vendor Flutter app | Flutter | Catalog, orders, integrations |
| Vendor Web | Next.js | Onboarding, store, **Billing Baba integration UI** |
| Admin panel | Next.js | Platform ops |
| Backend | Fastify + TypeScript + Drizzle | **Sole** PostgreSQL access |
| Database | PostgreSQL | Orders, payments, vendors, products, **integration_* tables** |

**Authoritative on NW:** order state, checkout prices shown to customers, coupons, wallet/settlement (contract: settlement sync **BLOCKED** Phase 2), `products.price` as marketplace listing.

**Not on NW:** BB godowns, BB ledger, BB sales document finalization.

Canonical architecture: `docs/ARCHITECTURE.md`, `docs/DATABASE.md`, `docs/API.md`.

### 2.2 Billing Baba (POS + inventory)

| Component | Stack | Role |
|-----------|-------|------|
| Client | Flutter (Drift/SQLite) | Offline-first sales, stock, sync queue |
| API | Fastify/Bun + Drizzle | Cloud PostgreSQL, sync API |
| Database | PostgreSQL (Neon) + local SQLite | Items, movements, sales_documents, **online_orders** |

**Authoritative on BB:** `items`, `stock_levels`, `inventory_movements`, `godowns`, `sales_documents`, `items.sale_price` / GST fields, invoice finalize.

**Not on BB:** NW delivery graph, NW Razorpay capture authority (NW sends payment snapshot only).

Canonical architecture: `docs/01-architecture.md`, `docs/04-database.md`, `docs/05-api.md`.

### 2.3 Integration is not a third database

Each app keeps its own PostgreSQL. Cross-system identity lives in:

- NW: `vendor_integrations` + `integration_*` tables keyed by shared `integration_id` (UUID).
- BB: `business_integrations` + same `integration_id` after link complete.

There is **no** shared DB, message bus, or duplicate product row — only mappings and events.

---

## 3. Frozen contract (shared intent)

Mirrored folders (keep byte-identical contract sections):

| Repo | Path |
|------|------|
| Nazdikwala | `nazdikwala/docs/integrations/` |
| Billing Baba | `billing-baba/docs/integrations/` |

Key files: `README.md`, `DATA_MODELS.md`, `API_CONTRACTS.md`, `NW_AUTH_CONFIG.md`, `ENV_MIGRATION.md`, amendments `AMENDMENT_v5.3_*.md`, `PROPOSED_AMENDMENTS_BB_TEAM.md` (NW).

### 3.1 Decision register (abbreviated)

| ID | Summary | Code status |
|----|---------|-------------|
| **B1** | BB owns canonical `sale_price`; NW owns marketplace listing price | Partial — NW ingest + settings |
| **B1.1** | Hybrid pricing source per business/product | Partial — NW PATCH settings + reconcile; UI mostly missing |
| **B2** | 1 BB item ↔ 1 NW product (`PRODUCT_ITEM`) | MATCH reconcile only |
| **B3** | BB godowns; NW sees aggregate availability | NW cache columns on `inventory`; no BB API |
| **B4** | Units via BB `item_units` | Metadata when BB payload present |
| **B5** | Categories not synced | As designed |
| **B6** | HYBRID media | Not implemented |
| **B7** | Block invoice finalize if unmapped lines | Needs BB order/finalize wiring |
| **B8** | Manual accept before invoice | Not wired on BB HTTP |
| **B9** | Limited `PARTY_CUSTOMER` | PARTY reconcile phase not run |
| **B10** | Events only after BB server commit | BB emitter missing |

Settlement and godown detail APIs: **BLOCKED / OUT_OF_SCOPE** in v4/v5 contract.

---

## 4. Implementation by system

### 4.1 Nazdikwala backend — services

Registered in `backend/src/services/index.ts`:

| Service | File | Responsibility |
|---------|------|----------------|
| `BillingBabaService` | `services/billing-baba-integration.service.ts` | connect, getStatus, getLinkStatus |
| `BillingBabaIntegrationService` | `integrations/billing-baba-integration.service.ts` | linkPreview, linkComplete, disconnect, reconnect, rotate, partner ping |
| `IntegrationReconcileService` | `services/integration-reconcile.service.ts` | INITIAL_RECONCILE, entity mappings, reconciliation status |
| `IntegrationEventIngestService` | `services/integration-event-ingest.service.ts` | Inbound `sync.product_item.*`, inventory |
| `IntegrationPricingService` | `services/integration-pricing.service.ts` | B1.1 settings, `PRICE_POLICY_RECONCILE` |
| `IntegrationAvailabilityService` | `services/integration-availability.service.ts` | NW reservations |
| `IntegrationOrderBridgeService` | `services/integration-order-bridge.service.ts` | Order outbox, BB order webhooks |
| `IntegrationOutboxService` | `services/integration-outbox.service.ts` | Delivery worker (started in `app.ts`) |
| `IntegrationMaintenanceService` | `services/integration-maintenance.service.ts` | Stale sync/outbox recovery |

**Order hook:** `OrderService` → bridge + outbox when integration wired.

### 4.2 Nazdikwala backend — HTTP routes (vendor JWT)

Prefix `/v1` — see `backend/src/routes/v1.routes.ts`:

- `POST/GET .../vendors/me/integrations/billing-baba/connect|status`
- `POST .../link/preview|complete`, `disconnect`, `reconnect`, `resync`
- `GET .../reconciliation`, `GET/PATCH .../entity-mappings`
- `PATCH .../settings`, `POST .../pricing/reconcile`
- `POST .../reservations` (+ release/consume)
- `GET .../vendors/me/orders/:orderId/billing-baba`

Partner/platform routes: `backend/src/routes/billing-baba-integration.routes.ts`.

Inbound webhooks: `POST /v1/webhooks/billing-baba` (+ `/catalog`, `/orders`) in `admin.routes.ts` with Partner-HMAC.

### 4.3 Billing Baba API — integration module

Path: `apps/api/src/modules/integrations/nazdikwala/`  
Webhook plugin: `apps/api/src/modules/integrations/webhooks/nazdikwala-webhooks.routes.ts` (mounted at `{apiPrefix}/webhooks/nazdikwala` in `modules/index.ts`).

| Route | Auth | Notes |
|-------|------|-------|
| `POST /integrations/nazdikwala/link/initiate` | BB JWT (owner/manager) | QR + manual code |
| `POST .../link/preview`, `/authorize`, `/complete` | Platform-HMAC | NW orchestrates |
| `GET .../status`, `POST .../disconnect`, `/reconnect`, `/resync` | BB JWT | |
| `POST .../credentials/rotate`, `/platform-secret/rotate` | BB JWT | |
| `POST .../partner/ping` | Partner-HMAC | |
| Platform helpers: `/platform/linked-business-display`, `/refresh-vendor-display`, `/platform/disconnect`, `/platform/link-state` | Platform-HMAC | Peer lifecycle / display |
| **`GET .../catalog/items`** | Partner-HMAC | Paginated BB items for NW `INITIAL_RECONCILE` (`nazdikwala-catalog.service.ts`) |
| **`GET .../online-orders`** | BB JWT | Operator inbox |
| **`PATCH .../online-orders/:id`** | BB JWT | `status: accepted\|rejected`, `finalize: true` → sales doc (`nazdikwala-online-order.service.ts`) |
| **`POST /webhooks/nazdikwala/orders`** | Partner-HMAC | NW order outbox (`sync.order.marketplace_created`) |
| **`POST /webhooks/nazdikwala/movement`** | Partner-HMAC | NW movement intent after invoice |

**Outbound BB → NW** (`nazdikwala-event-emitter.ts` + `nazdikwala-outbound-peer.client.ts`), requires `NAZDIKWALA_API_BASE_URL` + `connected` integration:

| Event | NW path | Trigger (today) |
|-------|---------|-----------------|
| `sync.product_item.updated` (PRICE_SYNC) | `/webhooks/billing-baba` | BB `item.service` sale price change |
| `sync.inventory.availability` | `/webhooks/billing-baba` | After NW movement webhook applied; not all POS stock edits |
| `billing_baba.online_order.status_updated` | `/webhooks/billing-baba/orders` | Accept/reject online order |
| `sync.invoice.created` | `/webhooks/billing-baba/orders` | Finalize online order |

**Still not in BB `apps/api/src`:**

- Full B10 emitters on every BB stock mutation (availability GET exists; events are partial)
- `GET/PATCH .../entity-mappings` mirror (NW remains SoT)
- `GET .../reconciliation` mirror
- `PATCH .../integrations/nazdikwala/settings` (B1.1 mirror)
- Generic integration events list/retry (NW-INT-060/061)

### 4.4 Billing Baba client

- `apps/client/lib/features/integrations/nazdikwala/` — status, link initiate, disconnect, reconnect, resync.
- Repository calls BB API only (not Nazdikwala directly).

### 4.5 Migrations summary

**Nazdikwala** (`backend/drizzle/`):

| Migration | Content |
|-----------|---------|
| `0031` | Extend `vendor_integrations` (BILLING_BABA, settings, integration_id, business_id) |
| `0032` | Integration enums + `integration_entity_mappings`, sync runs, checkpoints |
| `0033`–`0037` | Partner creds, events, outbox, reservations, platform secrets, auth hardening |
| `0038` | Outbound peer-not-ready handling |

**Billing Baba** (`apps/api/drizzle/migrations/`):

| Migration | Content |
|-----------|---------|
| `0076` | `business_integrations`, link challenges, auth codes, partner creds, nonces, idempotency, audit |
| `0077` | Platform secrets rotation |
| `0078` | Link challenge code lookup (pairing UX v5.3) |

BB **does not** have migrations for `integration_entity_mappings`, `integration_events`, `integration_sync_runs` (contract PROPOSED on BB side; NW has them).

---

## 5. Database alignment

### 5.1 Legend

| Tag | Meaning |
|-----|---------|
| **ALIGNED** | Same contract shape; both sides have migration/schema or mirrored columns |
| **NW_ONLY** | Table/column exists only in Nazdikwala DB |
| **BB_ONLY** | Table/column exists only in Billing Baba DB |
| **CONTRACT** | Specified in `DATA_MODELS.md` but not migrated on that side |
| **DOMAIN** | Core product tables (not integration-specific) |

### 5.2 Integration tables — bilateral matrix

| Table / concept | Contract | Nazdikwala | Billing Baba | Alignment |
|-----------------|----------|------------|----------------|-----------|
| `vendor_integrations` / `business_integrations` | Pairing root | ✅ `vendor_integrations` | ✅ `business_integrations` | **ALIGNED** (1:1 link via `integration_id`, `nazdikwala_vendor_id`, `billing_baba_business_id`) |
| `integration_link_challenges` | Pairing UX | — (state on NW via BB API) | ✅ | **BB_ONLY** (NW uses BB as SoT for challenges) |
| `integration_authorization_codes` | Link complete | — | ✅ | **BB_ONLY** |
| `integration_partner_credentials` | Partner-HMAC | ✅ (+ ciphertext on `vendor_integrations`) | ✅ | **ALIGNED** |
| `integration_platform_secrets` | Platform-HMAC rotation | ✅ | ✅ (`0077`) | **ALIGNED** |
| `integration_request_nonces` | Replay protection | ✅ | ✅ | **ALIGNED** |
| `integration_idempotency_keys` | HTTP idempotency | ✅ | ✅ | **ALIGNED** |
| `integration_audit_events` | Audit trail | ✅ | ✅ | **ALIGNED** |
| `integration_entity_mappings` | PRODUCT_ITEM, ORDER, INVOICE_REF… | ✅ | **CONTRACT** | **NW_ONLY** (BB must not duplicate mapping SoT — contract says canonical on both PROPOSED; **implementation is NW-only today**) |
| `integration_sync_runs` | Reconcile jobs | ✅ | **CONTRACT** | **NW_ONLY** |
| `integration_reconciliation_checkpoints` | Resume cursors | ✅ | **CONTRACT** | **NW_ONLY** |
| `integration_events` | Inbound dedup | ✅ | **CONTRACT** | **NW_ONLY** |
| `integration_outbound_deliveries` | NW → BB queue | ✅ | **CONTRACT** | **NW_ONLY** |
| `integration_media_mappings` | B6 | **CONTRACT** | **CONTRACT** | Not implemented either side |
| `integration_marketplace_reservations` | NW holds stock | ✅ | **CONTRACT** | **NW_ONLY** (by design B3 — BB does not model NW reservations) |

**Note for LLMs:** Contract text says several tables are “Both PROPOSED.” In **code**, Nazdikwala has shipped migrations; Billing Baba has **auth tables only**. Reconcile/mapping **run on NW** pulling BB catalog over HTTP (when BB ships the route).

### 5.3 Core domain — what each database owns

#### Billing Baba (inventory & documents) — **DOMAIN / BB_ONLY**

| Entity | Table(s) | Integration relevance |
|--------|----------|------------------------|
| Tenant | `businesses` | ↔ NW `vendors` via integration row |
| SKU / stock | `items`, `item_units`, `stock_levels`, `godowns`, `inventory_movements` | Source for availability & movement intents |
| Sales | `sales_documents`, lines | Invoice finalize (B7–B8) |
| Online channel | `online_orders` | Target for NW order webhooks (`external_order_id` = NW `orders.id`) |
| CRM | `parties` | B9 party mapping (deferred) |
| Media | `media_assets`, `item_images` | B6 (deferred) |
| Sync | `sync_mutation_acks`, `sync_command_acks` | B10 — integration must wait for server commit |

See `billing-baba/docs/04-database.md` for full Phase 1 entity map.

#### Nazdikwala (marketplace) — **DOMAIN / NW_ONLY**

| Entity | Table(s) | Integration relevance |
|--------|----------|------------------------|
| Tenant | `vendors`, `vendor_members` | ↔ BB `businesses` |
| Listing | `products`, `inventory` | `inventory.available_to_sell_quantity`, `bb_base_unit` added for BB sync |
| Orders | `orders`, `order_items` | Outbox payloads; snapshots immutable (B1) |
| Money | `payments`, `wallets`, `ledger_entries`, `settlements` | Out of integration v4 except payment snapshot on order |
| Catalog meta | `categories`, `master_products` | B5 — not synced |

See `nazdikwala/docs/DATABASE.md` (§5.4 `vendor_integrations`, §29 integration note — superseded in code by migrations `0031–0038`).

### 5.4 Shared enums (implemented on NW)

From migration `0032` et al. — contract enums exist in **Nazdikwala PostgreSQL**:

- `integration_entity_type`: `PRODUCT_ITEM`, `ORDER`, `INVOICE_REF`, `MEDIA_ASSET`, `PARTY_CUSTOMER`
- `integration_mapping_status`, `integration_match_method`
- `integration_sync_run_type`, `integration_reconcile_phase` (`MATCH` | `MEDIA` | `party` — worker runs **MATCH only**)

BB integration enums (migration `0076`): `integration_provider` (`nazdikwala`), `integration_status`, `integration_credential_status`, `integration_audit_actor`.

### 5.5 `vendor_integrations` (NW) vs `business_integrations` (BB)

| Field (concept) | Nazdikwala `vendor_integrations` | Billing Baba `business_integrations` |
|-----------------|----------------------------------|--------------------------------------|
| Integration UUID | `integration_id` | `integration_id` (PK) |
| Peer tenant ID | `billing_baba_business_id` | `nazdikwala_vendor_id` |
| Status | vendor integration status enum | `pending` \| `connected` \| `disconnected` |
| Settings JSON | `default_marketplace_pricing_source`, link step keys | Same pricing default on connect (partial) |
| Partner secret | encrypted columns + `integration_partner_credentials` | `integration_partner_credentials` |
| Health | `link_health` | via `last_error`, `last_event_at` |

Unique constraints: one connected vendor per BB business; one connected business per NW vendor (partial indexes on both sides).

### 5.6 Idempotency and money representation

| Concern | Nazdikwala | Billing Baba | Contract |
|---------|------------|--------------|----------|
| Order identity | `orders.id` (UUID) | `online_orders.external_order_id` | **ALIGNED** |
| Money in API | Minor units (paise) in integration payloads | BB items use decimal/money strings in app | Documented in `API_CONTRACTS.md` |
| NW product price | `numeric` in DB | — | Listing only |
| BB sale price | — | `items.sale_price` | Never written by NW |

---

## 6. Domain entity mapping

| Business concept | Billing Baba | Nazdikwala | Link mechanism |
|------------------|--------------|------------|----------------|
| Store / tenant | `businesses` | `vendors` | `vendor_integrations` ↔ `business_integrations` |
| Sellable SKU | `items` | `products` | `integration_entity_mappings` (`PRODUCT_ITEM`) |
| Stock truth | `stock_levels` + movements | `inventory` (cache + reservations) | Webhooks `sync.inventory.*` (partial) |
| Customer | `parties` | order `customer_snapshot` | `PARTY_CUSTOMER` (not implemented) |
| Marketplace order | `online_orders` | `orders` | Outbox + `ORDER` mapping |
| Invoice | `sales_documents` | `INVOICE_REF` mapping | Webhook `sync.invoice.created` |
| Category | `categories` | `categories` | Independent (B5) |
| Media | `media_assets` | `media_assets` / URLs | B6 not built |

**Barcode/SKU matching (NW reconcile):** `integration-mapping.service.ts` — `BARCODE_EXACT`, `SKU_EXACT`; ambiguous → `CONFLICT` / `REJECTED_AMBIGUOUS`.

---

## 7. Runtime flows

### 7.1 Pairing (implemented end-to-end)

```mermaid
sequenceDiagram
  participant BBApp as Billing Baba App
  participant BBAPI as BB API
  participant NWClient as NW Vendor App/Web
  participant NWAPI as NW API

  BBApp->>BBAPI: POST link/initiate (JWT)
  BBAPI-->>BBApp: challenge, code, QR

  NWClient->>NWAPI: POST link/preview
  NWAPI->>BBAPI: POST link/preview (Platform-HMAC)
  NWClient->>NWAPI: POST link/complete
  NWAPI->>BBAPI: link/authorize + link/complete
  NWAPI->>NWAPI: CONNECTED, store partner secret
  NWAPI->>NWAPI: scheduleInitialReconcile
```

QR format (NW): `billingbaba://pairing/v1/{base64url_token}` — `backend/src/utils/parse-pairing-qr.ts`, Flutter/web pairing parsers.

### 7.2 Initial reconcile (NW only today)

1. `IntegrationReconcileService` creates `integration_sync_runs` (`INITIAL_RECONCILE`, phase `MATCH`).
2. Fetches BB catalog via `billing-baba-catalog.client.ts` → **expects** `GET /integrations/nazdikwala/catalog/items` (404 in real BB → mock in dev).
3. Matches NW products; writes `integration_entity_mappings` with pricing metadata.

### 7.3 Catalog / inventory events (partial)

| Direction | Emitter | Receiver | Status |
|-----------|---------|----------|--------|
| BB → NW | BB worker (missing) | `IntegrationEventIngestService` | Ingest ✅ / emit ❌ |
| NW → BB | `IntegrationOutboxService` | BB webhook (missing) | Outbox ✅ / handler ❌ |

Ingest applies listing price only when `effective_marketplace_pricing_source = BILLING_BABA`.

### 7.4 Orders (partial)

| Step | Nazdikwala | Billing Baba |
|------|------------|--------------|
| Order placed | Builds `sync.order.marketplace_created`; outbox | Should create `online_orders` — **not wired** |
| Status updates | Ingest `billing_baba.online_order.status_updated` | Should send webhook — **not wired** |
| Invoice | Ingest `sync.invoice.created`, movement intent | `finalizeSalesDocument` exists internally; HTTP B8 **not wired** |

### 7.5 Reservations (NW-local)

`integration_marketplace_reservations` — does not call BB godowns. Consume/release tied to order bridge; movement intent queued to outbox.

### 7.6 Disconnect / split-brain risk

JWT disconnect on one side does **not** guarantee peer disconnect (v5.3 peer lifecycle **deferred**). NW may call Platform-HMAC `platform/disconnect` on vendor disconnect; BB may still show `connected` until BB operator disconnects.

---

## 8. Clients and UX

### 8.1 Nazdikwala Vendor Flutter

Path: `apps/vendor-app/lib/features/integrations/billing_baba/`

- Integration screen, QR scanner, pairing parser tests.
- Onboarding may link to integration.
- **Missing:** entity mapping UI, B1.1 pricing controls, reservations UI, per-order BB ref screen.

### 8.2 Nazdikwala Vendor Web

Path: `apps/vendor-web/src/features/integrations/`

- Full pairing flow: preview, QR dialog, complete, disconnect, reconnect, resync (`billing-baba-integration-view.tsx`).
- Connected panel/toolbar: partner ping, credential rotate, status refresh.
- **Not in web UI:** entity-mapping editor, B1.1 pricing settings, reservations (use NW vendor JWT APIs or Flutter gaps).

### 8.3 Billing Baba Flutter

Path: `apps/client/lib/features/integrations/nazdikwala/`

- Desktop + mobile integration screens.
- Initiate link (shows QR/code for NW), disconnect, reconnect, resync.
- **`nazdikwala_online_orders_screen.dart`:** list pending orders, Accept / Reject / Invoice (finalize).

### 8.4 Customer / admin

No Billing Baba surfaces in Nazdikwala customer app or admin panel (integration secrets rotatable via NW admin API only).

---

## 9. Configuration and tests

### 9.1 Critical environment variables (Nazdikwala)

See `backend/.env.example`, `docs/integrations/NW_AUTH_CONFIG.md`, `IMPLEMENTATION_STATUS.md` §8.

| Variable | Role |
|----------|------|
| `INTEGRATION_SECRET_ENCRYPTION_KEY` | Crypto for integration module |
| `BILLING_BABA_INTEGRATION_PLATFORM_SECRET` | Verify BB→NW Platform-HMAC |
| `BILLING_BABA_API_BASE_URL` | Link client + Partner-HMAC catalog/outbox |
| `BILLING_BABA_WEBHOOK_ORDERS_PATH` / `..._MOVEMENT_PATH` | Outbox targets (default `webhooks/nazdikwala/...`) |
| `INTEGRATION_CREDENTIALS_KEY` | Partner secret encryption |

If `loadIntegrationConfig()` is null, integration services are not constructed (503 on link routes).

### 9.2 Billing Baba

| Variable | Role |
|----------|------|
| `NAZDIKWALA_INTEGRATION_PLATFORM_SECRET` / `INTEGRATION_PLATFORM_SECRET` | Platform-HMAC (must match NW) |
| NW peer URL + secrets | For `nazdikwala-peer-client` (disconnect notify — best effort) |

### 9.3 Tests

**Nazdikwala** (`backend/tests/`):

- `billing-baba-bilateral.acceptance.test.ts` — live NW↔BB (`REQUIRE_INTEGRATION_ACCEPTANCE=1`)
- `billing-baba-platform-auth.test.ts`, `billing-baba-integration-idempotency.test.ts`
- `billing-baba-bilateral.acceptance.test.ts` — optional live BB (`BILLING_BABA_E2E_URL`)

**Billing Baba** (`apps/api/tests/`):

- `integration/nazdikwala-integration-auth.integration.test.ts`
- `integration/nazdikwala-bilateral.acceptance.test.ts`
- Scripts: `apps/api/scripts/integration-e2e/`

### 9.4 Mock layer caveat

NW always calls the frozen catalog path `/integrations/nazdikwala/catalog/items` on live BB.

---

## 10. Gaps and forward direction

### 10.1 Critical path (remaining for production-grade sync)

| Priority | Owner | Deliverable | Status |
|----------|-------|-------------|--------|
| P0 | Both | Staging: real secrets, `NAZDIKWALA_API_BASE_URL` on BB, bilateral acceptance green | **Open** |
| P0 | Billing Baba | `GET .../catalog/items` | **Done** |
| P0 | Billing Baba | `POST .../webhooks/nazdikwala/orders` + `/movement` | **Done** |
| P0 | Billing Baba | Online order ingest + accept/finalize (B7–B8) | **Done** (Flutter UI + API) |
| P1 | Billing Baba | B10: emit availability on **all** server-committed stock changes (not only NW movement path) | **Partial** |
| P1 | Billing Baba | Emit `sync.product_item.*` on item create / non-price field changes | **Partial** (price only) |
| P1 | Billing Baba | `GET .../availability` aggregate API | **Not built** |
| P1 | Both | HMAC test vector sign-off (`PROPOSED_AMENDMENTS_BB_TEAM.md`) | **Open** |

### 10.2 Product / ops (parallel)

| Priority | Owner | Deliverable |
|----------|-------|-------------|
| P2 | Nazdikwala | Vendor UI: entity mappings list/patch, B1.1 pricing source |
| P2 | Billing Baba | `PATCH .../integrations/nazdikwala/settings` mirror for pricing policy |
| P2 | Billing Baba | `GET .../availability` (aggregate godown policy) |
| P3 | Both | B6 media HYBRID, B9 PARTY phase, MEDIA reconcile phase |
| P3 | Both | v5.3 peer lifecycle (platform disconnect sync) after amendment acceptance |
| — | Both | Settlement (explicitly BLOCKED Phase 2) |

### 10.3 Suggested phase plan for LLM / PM agents

```text
Phase 0 (done): Auth + link + NW integration schema + NW workers
Phase 1 (mostly done in code): BB catalog + inbound webhooks + order operator path + BB→NW emitters (narrow)
Phase 1b (current ops): Staging bilateral acceptance + secret alignment + disable NW mock
Phase 2: Full B10 inventory loop + BB availability GET + tighter NW reservations vs BB stock
Phase 3: Vendor mapping/pricing UI on NW, B1.1 settings mirror on BB, production hardening
Phase 4: Media, parties, categories, v5.3 peer lifecycle (product/amendment gated)
```

### 10.4 What not to do

- Do not add a second mapping table (`product_integration_links` was explicitly rejected in contract).
- Do not let NW writes change BB `items.sale_price`.
- Do not connect Flutter clients to peer PostgreSQL — only Fastify APIs.
- Do not treat `docs/integrations/README.md` `implementation_status: PROPOSED` as “nothing built.”

---

## 11. File index (for automated exploration)

### Nazdikwala

| Area | Paths |
|------|-------|
| Schema | `backend/src/db/schema/platform.ts`, `integration.ts`, `integration-billing-baba.ts`, `integration-platform.ts` |
| Integrations | `backend/src/integrations/billing-baba-*.ts`, `platform-hmac*.ts`, `partner-hmac.middleware.ts` |
| Services | `backend/src/services/integration-*.ts`, `billing-baba-integration.service.ts` |
| Routes | `backend/src/routes/v1.routes.ts`, `billing-baba-integration.routes.ts`, `admin.routes.ts` |
| Clients | `backend/src/clients/billing-baba*.ts` |
| Migrations | `backend/drizzle/0031_*.sql` … `0038_*.sql` |
| Vendor app | `apps/vendor-app/lib/features/integrations/billing_baba/` |
| Vendor web | `apps/vendor-web/src/features/integrations/`, `src/lib/billing-baba-*.ts` |
| Status doc | `docs/integrations/IMPLEMENTATION_STATUS.md` |

### Billing Baba

| Area | Paths |
|------|-------|
| Integration module | `apps/api/src/modules/integrations/nazdikwala/*` |
| Integration schema | `apps/api/src/db/schema/integrations/tables.ts` |
| Core inventory | `apps/api/src/db/schema/inventory/tables.ts` |
| Online orders | `apps/api/src/db/schema/sync/tables.ts` |
| Client | `apps/client/lib/features/integrations/nazdikwala/` |
| Migrations | `apps/api/drizzle/migrations/0076_*.sql`, `0077_*.sql`, `0078_*.sql` |
| Docs | `docs/integrations/*`, `docs/04-database.md` |

---

## 12. Related docs (do not treat as implementation truth alone)

| Document | Role |
|----------|------|
| `nazdikwala/docs/integrations/IMPLEMENTATION_STATUS.md` | **NW implementation SoT** (endpoint matrix, env, tests) |
| `nazdikwala/docs/integrations/API_CONTRACTS.md` | Frozen API; some status labels stale |
| `billing-baba/docs/integrations/BB_AUTH_IMPLEMENTATION.md` | BB auth SoT |
| `billing-baba/docs/integrations/INTEGRATION_AUTH_IMPLEMENTATION_REPORT.md` | Auth phase report |
| `billing-baba/docs/integrations/DATA_MODELS.md` | Footer “implementation status” table outdated vs `0076` migration |
| `nazdikwala/docs/DATABASE.md` §29 | Early integration note; use migrations 0031+ instead |

---

## 13. Manual test playbook (what you can verify today)

Use this when both APIs run against real PostgreSQL. Align secrets per `docs/integrations/NW_AUTH_CONFIG.md` and BB `docs/integrations/BB_AUTH_IMPLEMENTATION.md`.

### 13.1 Prerequisites checklist

| Check | Nazdikwala | Billing Baba |
|-------|------------|--------------|
| Platform secret | `BILLING_BABA_INTEGRATION_PLATFORM_SECRET` | `NAZDIKWALA_INTEGRATION_PLATFORM_SECRET` (same value) |
| API bases | `BILLING_BABA_API_BASE_URL` = `http://host:port/api/v1` | `NAZDIKWALA_API_BASE_URL` = `http://host:port/v1` |
| Integration crypto | `INTEGRATION_SECRET_ENCRYPTION_KEY`, `INTEGRATION_CREDENTIALS_KEY` | Same pattern |
| Migrations | `0031`–`0038` applied | `0076`–`0078` applied |

Automated bilateral path: `billing-baba/apps/api/scripts/integration-e2e/README.md` with `REQUIRE_INTEGRATION_ACCEPTANCE=1`.

### 13.2 Pairing (fully wired — best first test)

1. **BB:** Settings → Nazdikwala integration → **Initiate link** (QR + numeric code).
2. **NW vendor-web** (`/integrations`) or **vendor Flutter** → enter code or scan QR → preview business name → **Complete link**.
3. **Expect:** `CONNECTED` on both sides; shared `integration_id`; partner ping succeeds (NW vendor-web **Test connection** or `POST .../partner/ping`).

### 13.3 Catalog match (needs BB items + NW products with same barcode/SKU)

1. Create items in BB with barcode/SKU; create NW vendor products with matching identifiers.
2. On link (or `POST .../resync` on either side where applicable), NW runs `INITIAL_RECONCILE`.
3. **Verify:** `GET /v1/vendors/me/integrations/billing-baba/entity-mappings` shows `PRODUCT_ITEM` rows `ACTIVE` where matched.
4. **Verify:** `GET {BB}/integrations/nazdikwala/catalog/items` with Partner-HMAC returns those items (integration test: `nazdikwala-catalog.integration.test.ts`).

### 13.4 Pricing sync (B1.1 when effective source is BB)

1. NW `PATCH .../billing-baba/settings` → `default_marketplace_pricing_source: BILLING_BABA` (API; no vendor-web UI).
2. Change BB item **sale price** (item update API or POS).
3. **Expect:** BB emits `sync.product_item.updated` → NW ingest updates listing price when policy applies.

### 13.5 Marketplace order → BB → NW status (happy path)

1. Place customer order on NW for a **mapped** product (payment flow as usual).
2. **Expect:** NW outbox delivers to `POST {BB}/webhooks/nazdikwala/orders`; row in BB `online_orders`.
3. **BB Flutter:** Nazdikwala marketplace orders → **Accept** → NW order moves toward `CONFIRMED`; **Invoice** (finalize) creates sales document, emits `sync.invoice.created`.
4. **Expect:** NW `GET .../orders/:id/billing-baba` shows BB refs; invoice mapping + movement intent outbox (if configured).

### 13.6 Reservations (NW-only; no BB stock lock)

`POST /v1/vendors/me/integrations/billing-baba/reservations` with mapped `product_id` — holds quantity in NW DB until release/consume. Does not decrement BB godown until movement webhook after invoice path.

### 13.7 What is **not** a fair manual test yet

| Scenario | Why |
|----------|-----|
| BB POS sale instantly updates NW stock | BB does not emit availability on every movement |
| NW pulls live stock without webhook | No `GET .../availability` on BB |
| Category/media/party sync | CONTRACT phases not implemented |
| Settlement / wallet sync | BLOCKED Phase 2 |
| Disconnect on one side auto-disconnects peer | v5.3 peer lifecycle **deferred** |

### 13.8 Unit / integration tests (per repo)

| Repo | Command | Covers |
|------|---------|--------|
| NW | `backend/tests/billing-baba-*.test.ts` | Link, reconcile (mock), webhooks, orders, idempotency |
| BB | `bun test apps/api/tests/integration/nazdikwala-*.ts` | Auth, catalog, webhooks, online orders (needs `DATABASE_URL`) |

---

## Appendix A — Contract endpoint matrix (condensed)

Full matrix: `docs/integrations/IMPLEMENTATION_STATUS.md` §4 (**note:** that file's BB column is stale as of 2026-11-10; prefer this appendix + source routes).

| Area | Nazdikwala | Billing Baba |
|------|------------|--------------|
| Link / preview / complete | ✅ | ✅ |
| Status | ✅ | ✅ |
| Disconnect / reconnect / rotate | ✅ | ✅ |
| Catalog GET | ✅ (live + mock) | ✅ |
| Entity mappings API | ✅ | ❌ (NW SoT) |
| Webhooks BB → NW | ✅ receive | ✅ send (emitter) |
| Webhooks NW → BB | ✅ send (outbox) | ✅ receive |
| Reservations | ✅ | ❌ (by design) |
| Orders E2E | ✅ (needs live env) | ✅ |

---

## Appendix B — Glossary for LLMs

| Term | Meaning |
|------|---------|
| `integration_id` | UUID shared by both sides for one BB business ↔ NW vendor link |
| `PRODUCT_ITEM` | Mapping type for item/product link |
| Platform-HMAC | Bootstrap auth for link/* using shared platform secret |
| Partner-HMAC | Ongoing server-to-server auth using per-integration `partner_secret` |
| `MATCH` phase | Barcode/SKU reconcile only (no media/party) |
| Outbox | `integration_outbound_deliveries` retry queue to BB |
| `online_orders` | BB table for external marketplace orders |
| B1.1 | Hybrid marketplace pricing source policy |

---

*Analysis maintained for humans and LLMs. Rev 2026-11-14-r2: Billing Baba catalog, inbound webhooks, and online-order operator paths confirmed in `billing-baba/apps/api`. Refresh `docs/integrations/IMPLEMENTATION_STATUS.md` when matrices change; run `graphify update .` after backend edits.*