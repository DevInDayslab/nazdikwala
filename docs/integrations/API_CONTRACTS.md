# Billing Baba × NazdikWala — API Contracts

```yaml
integration_contract_version: "2026-11-09.5.2"
contract_freeze_status: FROZEN
schema_versions:
  envelope: 1
  order_payload: 1
  sync_event: 1
  entity_change: 1  # deprecated alias of sync_event
  reconciliation_status: 1
  signing: 1
```

**Scope (v5):** v4 integration + **B1.1 hybrid marketplace pricing** ([README](./README.md#b11--hybrid-marketplace-pricing-policy-v5-documented--not-implemented)). `contract_freeze_status: FROZEN`; pricing policy **DOCUMENTED**, not **IMPLEMENTED**.

**Repository:** Nazdikwala (`backend/`). Mirror contract: `billing-baba/docs/integrations/API_CONTRACTS.md` (must match `integration_contract_version`).

**Status legend:** `IMPLEMENTED` (in `backend/src` today) · `PROPOSED` (specified here, not deployed) · `WEBHOOK` · `BLOCKED` (Phase 2)

---

## Conventions

### Base URLs

| Environment | Nazdikwala API | Billing Baba API |
|-------------|----------------|------------------|
| Local | `http://localhost:8080/v1` | `http://localhost:3000/api/v1` |
| Production | `{{NAZDIKWALA_API}}/v1` | `{{BILLING_BABA_API_BASE_URL}}` |

### Authentication

| Scheme | Use |
|--------|-----|
| `Bearer` (user JWT) | Vendor/customer UI routes (`authenticate` + `requireVendor`) |
| `Partner-HMAC` | Server-to-server integration routes and webhooks (**PROPOSED** — see [Signing](#webhook-and-partner-request-signing-v1)) |
| `Partner-Bearer` | **DEFERRED** optional alt; v4 implements **Partner-HMAC** only |

`integration_id` identifies the link. It is **not** a credential.

### Mandatory fields

**REST mutations** (request body or headers):

| Field | Location | Required |
|-------|----------|----------|
| `schema_version` | Body | Yes |
| `idempotency_key` | Header `Idempotency-Key` or body | Yes for create/mutate |
| `correlation_id` | Header `X-Request-Id` | Recommended |
| `integration_id` | Body/path | Yes when acting as integration |

**Webhook / event bodies:**

| Field | Required |
|-------|----------|
| `schema_version` | Yes (`1`) |
| `event_id` | Yes (UUID, unique per sender) |
| `integration_id` | Yes |
| `occurred_at` | Yes (ISO 8601 UTC) |
| `event_type` | Yes |
| `data` | Yes (event-specific) |

**Pagination (list endpoints):** query `limit` (1–100), `cursor`; response `data`, `next_cursor`.

**Errors:**

Nazdikwala (Fastify):

```json
{
  "statusCode": 409,
  "error": "Conflict",
  "message": "Order already linked",
  "code": "ORDER_ALREADY_INVOICED",
  "retryable": false,
  "correlation_id": "..."
}
```

Billing Baba:

```json
{
  "error": {
    "code": "ONLINE_ORDER_DUPLICATE",
    "message": "External order already exists",
    "retryable": false
  }
}
```

| HTTP | Meaning |
|------|---------|
| 400 | Validation |
| 401 | Auth / signature |
| 403 | Role or integration scope |
| 404 | Resource |
| 409 | Conflict / duplicate / state — includes `STALE_REVISION`, `SKIPPED_ECHO` (idempotent ack) |
| 422 | Business rule — `UNMAPPED_ORDER_LINE`, `UNIT_NOT_MAPPED`, `QUANTITY_PRECISION` |
| 429 | Rate limit (`retryable: true`) |
| 503 | Upstream BB unavailable (`retryable: true`) |

**Rate limits:** Numeric caps **DEFERRED** to implementation tuning; classes: `link`, `catalog`, `webhook`, `reservation`.

**Timeouts:** Webhook receiver must ack within **10s** (202/200); heavy work async. Client HTTP timeout **30s** unless streaming.

### Money

| System | Integration wire format |
|--------|-------------------------|
| Nazdikwala | Integer **minor units** (paise), `currency: "INR"` |
| Billing Baba | Decimal **strings** `NUMERIC(18,4)` in JSON |

Conversion: `bb_amount = (minor_units / 100).toFixed(4)` — document in payloads with both where crossing systems.

---

## Webhook and partner request signing (v1)

**Algorithm (PROPOSED — freeze at Contract Freeze Gate):**

```text
timestamp = unix_seconds (string)
signed_payload = timestamp + "." + raw_request_body_utf8
signature = hex(HMAC_SHA256(partner_secret, signed_payload))
```

**Headers:**

| Header | Value |
|--------|-------|
| `X-Integration-Timestamp` | `timestamp` |
| `X-Integration-Signature` | `signature` |
| `X-Integration-Integration-Id` | UUID |

**NW → BB alias (deprecated name, same algorithm):** `X-Nazdikwala-Signature` = `X-Integration-Signature`.

**Replay protection:** Reject if `abs(now - timestamp) > 300` seconds.

**Secret:** Issued at link complete; stored server-side only; rotatable via `NW-INT-012` / `BB-INT-012`.

---

## Canonical schemas

### Envelope v1

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "correlation_id": "uuid-or-string",
  "occurred_at": "2026-11-09T10:00:00Z"
}
```

### Order payload v1 (`order_payload` inside webhook)

Stored in BB `online_orders.order_payload` (full JSON). Nazdikwala sends this shape on order webhooks.

```json
{
  "schema_version": 1,
  "nazdikwala_order_id": "uuid",
  "order_number": "NW-ORD-...",
  "vendor_id": "uuid",
  "integration_id": "uuid",
  "order_status": "PENDING_VENDOR_ACCEPTANCE",
  "payment_mode": "DIRECT_UPI",
  "payment_status": "PENDING",
  "fulfillment_type": "VENDOR_DELIVERY",
  "placed_at": "2026-11-09T10:00:00Z",
  "expires_at": "2026-11-09T10:05:00Z",
  "customer_snapshot": {
    "name": "string",
    "phone": "string",
    "address": "string"
  },
  "totals": {
    "subtotal_minor": 10000,
    "delivery_fee_minor": 500,
    "platform_fee_minor": 0,
    "tax_minor": 0,
    "discount_minor": 0,
    "total_minor": 10500,
    "currency": "INR"
  },
  "lines": [
    {
      "line_id": "uuid",
      "product_id": "uuid",
      "product_name_snapshot": "string",
      "quantity": 2,
      "unit_price_minor": 5000,
      "unit_name": "piece",
      "quantity_label": "500g",
      "mapping_status": "ACTIVE",
      "billing_baba_item_id": "uuid-or-null"
    }
  ],
  "payment_reference": {
    "nazdikwala_payment_status": "PENDING",
    "provider": null,
    "reference_note": "Marketplace payment; do not capture again in BB"
  }
}
```

`mapping_status` per line: `ACTIVE` | `UNMAPPED` | `CONFLICT` | `DISABLED`.

**B7:** Accept **allowed** with `UNMAPPED` lines. Invoice finalize **blocked** — `422` `UNMAPPED_ORDER_LINE` if any line is not `ACTIVE` with `billing_baba_item_id`.

### Availability signal v1 (BB → NW)

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "billing_baba_item_id": "uuid",
  "available_to_sell_quantity": "12.0000",
  "base_unit": "piece",
  "marketplace_godown_policy": "SUM_ALL_GODOWNS",
  "computed_at": "2026-11-09T10:00:00Z",
  "stale_after": "2026-11-09T10:15:00Z"
}
```

### Sync event envelope v1 (entity_change schema) (bidirectional)

All non-order shared-entity updates use this envelope on webhooks `POST /v1/webhooks/billing-baba` and `POST /api/v1/webhooks/nazdikwala`.

```json
{
  "schema_version": 1,
  "event_id": "uuid",
  "event_type": "sync.product_item.updated",
  "integration_id": "uuid",
  "occurred_at": "2026-11-09T10:00:00Z",
  "origin_system": "BILLING_BABA",
  "origin_entity_id": "uuid",
  "origin_revision": "42",
  "causation_event_id": null,
  "echo_suppress_key": "sha256hex",
  "idempotency_key": "uuid",
  "correlation_id": "uuid",
  "data": {
    "entity_type": "PRODUCT_ITEM",
    "entity_mapping_id": "uuid",
    "billing_baba_item_id": "uuid",
    "nazdikwala_product_id": "uuid",
    "change_kind": "CREATE|UPDATE|ARCHIVE|PRICE_SYNC|PRICE_LOCAL",
    "effective_marketplace_pricing_source": "BILLING_BABA",
    "fields": {
      "name": { "value": "string", "op": "set" },
      "bb_sale_price": { "value": "123.4500", "op": "set", "authority": "BILLING_BABA", "applies_to_listing": true },
      "nw_marketplace_price": { "value": "129.00", "op": "set", "authority": "NAZDIKWALA", "applies_to_listing": true }
    },
    "media": [],
    "inventory": null
  }
}
```

**Standard `event_type` names (freeze):**

| event_type | Direction |
|------------|-----------|
| `sync.product_item.created` / `.updated` / `.archived` | Both |
| `sync.media.updated` | Both |
| `sync.party.created` / `.updated` | **v4** limited fields (name, phone, email) — see README B9 |
| `sync.inventory.movement_intent_requested` | NW → BB (idempotent `movement_intent_id`) |
| `sync.inventory.movement_recorded` | BB → NW after ledger write |
| `sync.inventory.availability` | BB → NW |
| `sync.order.marketplace_created` | NW → BB (order payload v1) |
| `sync.invoice.created` | BB → NW |
| `sync.reconcile.progress` | Both (internal UI) |

**Loop rule:** See normative apply decision in [DATA_MODELS.md](./DATA_MODELS.md#loop-prevention-normative). Receiver skips when `echo_suppress_key` already `APPLIED`/`SKIPPED_ECHO`, or when `origin_revision` is stale for the field's SoT owner (`STALE_REVISION`).

**Price apply (B1.1):** NW receiver applies `bb_sale_price` → `products.price` only when `effective_marketplace_pricing_source = BILLING_BABA` and `change_kind = PRICE_SYNC`. BB receiver **never** applies `nw_marketplace_price` to `items.sale_price`. `PRICE_LOCAL` does not propagate cross-platform.

### Reconciliation status v1

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "reconciliation_status": "IN_PROGRESS",
  "sync_run_id": "uuid",
  "percent_complete": 42,
  "entity_type": "PRODUCT_ITEM",
  "phase": "MATCH",
  "counters": {
    "linked": 10,
    "created": 5,
    "conflicts": 1,
    "failed": 0
  },
  "occurred_at": "ISO-8601"
}
```

---

## Endpoint catalog

### Business linking

#### NW-INT-001 · `POST /v1/vendors/me/integrations/billing-baba/connect` — **IMPLEMENTED** (stub)

**Auth:** Bearer vendor JWT  
**Request:**

```json
{
  "schema_version": 1,
  "external_store_id": "uuid",
  "idempotency_key": "uuid"
}
```

`external_store_id` = Billing Baba `businesses.id` (**PROPOSED** semantics; today optional string).

**Response (current stub):**

```json
{
  "schema_version": 1,
  "id": "uuid",
  "provider": "BILLING_BABA",
  "status": "PENDING",
  "external_store_id": "string",
  "message": "string",
  "integration_id": null
}
```

**Note:** Does not perform challenge-based link yet. Replace with freeze gate flow NW-INT-003–006.

---

#### NW-INT-002 · `GET /v1/vendors/me/integrations/billing-baba` — **IMPLEMENTED** (stub)

**Auth:** Bearer vendor JWT  
**Response:**

```json
{
  "schema_version": 1,
  "connected": false,
  "status": "PENDING",
  "external_store_id": "string",
  "integration_id": null,
  "last_sync_at": null,
  "last_error": "string",
  "settings": {
    "default_marketplace_pricing_source": "BILLING_BABA"
  }
}
```

`settings` omitted until B1.1 implemented; clients must default to `BILLING_BABA`.

---

#### NW-INT-002c · `PATCH /v1/vendors/me/integrations/billing-baba/settings` — **PROPOSED** (B1.1)

**Auth:** Bearer vendor JWT · **Idempotency-Key** required.

**Request:**

```json
{
  "schema_version": 1,
  "default_marketplace_pricing_source": "BILLING_BABA",
  "idempotency_key": "uuid"
}
```

**Validation:** enum only; reject unknown values `400 INVALID_PRICING_SOURCE`.

**Response:** settings v1 + `price_policy_reconcile_run_id` when default changed (may be `null` if no-op).

**Side effects:** Does **not** bulk-update `products.price` inline; enqueues `PRICE_POLICY_RECONCILE` for mappings with `override = null` only.

**BB mirror:** `PATCH /api/v1/integrations/nazdikwala/settings` (BB operator; same body semantics).

---

#### NW-INT-002b · `GET /v1/vendors/me/integrations/billing-baba/status` — **PROPOSED**

Alias of NW-INT-002 with health fields:

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "status": "CONNECTED",
  "last_event_at": "ISO-8601",
  "last_sync_at": "ISO-8601",
  "last_error": null,
  "link_health": "ok|degraded|error"
}
```

---

#### NW-INT-003a · `POST /v1/vendors/me/integrations/billing-baba/link/preview` — **IMPLEMENTED** (v5.3)

**Auth:** Vendor JWT; vendor owner

Non-consuming proxy to BB-INT-001c for confirmation UI. Does not connect accounts. See [AMENDMENT_v5.3_pairing_ux.md](./AMENDMENT_v5.3_pairing_ux.md).

---

#### NW-INT-003 · `POST /v1/vendors/me/integrations/billing-baba/link/complete` — **IMPLEMENTED**

Vendor owner submits BB-issued challenge.

**Request:**

```json
{
  "schema_version": 1,
  "link_challenge_id": "uuid",
  "challenge_code": "123456",
  "idempotency_key": "uuid"
}
```

**Response:**

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "status": "CONNECTED",
  "billing_baba_business_id": "uuid",
  "partner_credentials_issued": true
}
```

**Errors:** `401` invalid code · `409` challenge consumed/expired · `403` not vendor owner

---

#### BB-INT-001 · `POST /api/v1/integrations/nazdikwala/link/initiate` — **IMPLEMENTED**

**Auth:** Bearer BB user JWT; role `owner` or `manager`

**Request:**

```json
{
  "schema_version": 1,
  "business_id": "uuid",
  "idempotency_key": "uuid"
}
```

**Response:**

```json
{
  "schema_version": 1,
  "link_challenge_id": "uuid",
  "challenge_code": "123456",
  "expires_at": "ISO-8601",
  "qr_payload": "billingbaba://integration-link/{link_challenge_id}"
}
```

Challenge single-use; code stored hashed server-side.

---

#### BB-INT-001b · `POST /api/v1/integrations/nazdikwala/link/authorize` — **IMPLEMENTED**

#### BB-INT-002 · `POST /api/v1/integrations/nazdikwala/link/complete` — **IMPLEMENTED**

**Auth:** Bearer BB owner/manager **or** Partner-HMAC from NW (mutual complete)

**Request:**

```json
{
  "schema_version": 1,
  "link_challenge_id": "uuid",
  "nazdikwala_vendor_id": "uuid",
  "integration_id": "uuid",
  "idempotency_key": "uuid"
}
```

**Response:** `{ "data": { "status": "CONNECTED", "integration_id": "uuid" } }`

---

#### BB-INT-003 · `GET /api/v1/integrations/nazdikwala/status` — **PROPOSED**

**Auth:** Bearer BB JWT scoped to business

**Response:**

```json
{
  "data": {
    "schema_version": 1,
    "integration_id": "uuid",
    "status": "CONNECTED",
    "nazdikwala_vendor_id": "uuid",
    "last_event_at": "ISO-8601",
    "last_error": null,
    "link_health": "ok"
  }
}
```

---

#### NW-INT-011 · `POST .../disconnect` · BB-INT-011 · `POST .../disconnect` — **PROPOSED**

Revokes partner credentials; sets status `DISCONNECTED`; retains `integration_id` for audit.

#### NW-INT-012 · `POST .../credentials/rotate` — **PROPOSED**

Issues new `partner_secret`; invalidates previous after **24h** grace period (both directions accept old secret).

---

### Product catalog

#### BB-INT-020 · `GET /api/v1/integrations/nazdikwala/catalog/items` — **PROPOSED**

**Auth:** Partner-HMAC or integration token  
**Query:** `cursor`, `limit`, `updated_since` (ISO-8601)

**Response:** paginated BB items (subset of inventory item DTO): `id`, `name`, `barcode`, `sale_price`, `mrp`, `base_unit`, `item_units[]`, `has_stock_tracking`, `is_deleted`.

---

#### NW-INT-020 · `POST /v1/vendors/me/integrations/billing-baba/products/import` — **PROPOSED** (secondary / operator)

**Superseded for normal UX by `SYNC-001` automatic reconcile** — kept for admin backfill only.

**Auth:** Bearer vendor · **Idempotency-Key** required

**Request:**

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "mode": "full|incremental",
  "idempotency_key": "uuid"
}
```

**Response:**

```json
{
  "schema_version": 1,
  "sync_run_id": "uuid",
  "status": "RUNNING",
  "links_created": 0,
  "links_updated": 0,
  "conflicts": []
}
```

---

#### NW-INT-021 · `GET /v1/vendors/me/integrations/billing-baba/product-links` — **PROPOSED**

**Query:** `cursor`, `limit`, `link_status`

**Response:**

```json
{
  "schema_version": 1,
  "data": [
    {
      "product_id": "uuid",
      "billing_baba_item_id": "uuid",
      "link_status": "ACTIVE",
      "last_synced_at": "ISO-8601"
    }
  ],
  "next_cursor": "string"
}
```

---

#### NW-INT-022 · `PATCH /v1/vendors/me/integrations/billing-baba/product-links/{productId}` — **PROPOSED**

Manual conflict resolution: set `link_status`, optional `billing_baba_item_id`.

---

#### WEBHOOK · BB-INT-023 · `POST /v1/webhooks/billing-baba/catalog` — **PROPOSED**

Event `catalog.item.updated` with `billing_baba_item_id`, availability signal optional.

---

### Inventory

#### BB-INT-030 · `GET /api/v1/integrations/nazdikwala/availability` — **PROPOSED**

Bulk or per-item **available-to-sell** from BB (aggregated; no godown list). Policy: `marketplace_godown_policy` on integration settings — default `SUM_ALL_GODOWNS` ([DATA_MODELS](./DATA_MODELS.md#marketplace_godown_policy-proposed-on-business_integrationssettings)).

---

#### NW-INT-030 · `POST /v1/vendors/me/integrations/billing-baba/reservations` — **PROPOSED**

**Idempotency-Key** required. Marketplace reservation only — does not change BB stock.

**Request:**

```json
{
  "schema_version": 1,
  "integration_id": "uuid",
  "product_id": "uuid",
  "quantity": 2,
  "nazdikwala_order_id": "uuid",
  "expires_at": "ISO-8601",
  "idempotency_key": "uuid"
}
```

**Response:** `{ "reservation_id": "uuid", "status": "ACTIVE" }`

---

#### NW-INT-031 · `POST .../reservations/{reservationId}/release` — **PROPOSED**

#### NW-INT-032 · `POST .../reservations/{reservationId}/consume` — **PROPOSED**

Consume on BB invoice finalize acknowledgment.

---

### Orders and invoices

#### WEBHOOK · NW-INT-040 · Nazdikwala → Billing Baba — **PROPOSED**

**Route (BB):** `POST /api/v1/webhooks/nazdikwala/orders`  
**Signing:** v1 · **Idempotency:** `event_id` + `uq_online_orders_business_external`

**Body:**

```json
{
  "schema_version": 1,
  "event_id": "uuid",
  "event_type": "sync.order.marketplace_created",
  "integration_id": "uuid",
  "occurred_at": "ISO-8601",
  "idempotency_key": "uuid",
  "data": {
    "external_order_id": "uuid",
    "business_id": "uuid",
    "order_payload": { }
  }
}
```

`external_order_id` = `nazdikwala_order_id` = NW `orders.id` (not `order_number`).

**Response:** `202` `{ "accepted": true, "online_order_id": "uuid" }`  
**Duplicate:** `200` or `409` with `retryable: false`, same `online_order_id`

---

#### BB-INT-040 · `GET /api/v1/online-orders` — **PROPOSED** (documented in `docs/05-api.md`, not in code)

#### BB-INT-041 · `PATCH /api/v1/online-orders/{id}` — **PROPOSED**

Accept/reject (**B8:** manual accept default). Accept does **not** require all lines mapped (**B7**).

**Request (accept):**

```json
{
  "schema_version": 1,
  "status": "accepted",
  "idempotency_key": "uuid",
  "finalize": false,
  "party_id": "uuid-or-null"
}
```

Optional `party_id` when `PHONE_E164_EXACT` party match exists (**B9**).

**Request (finalize — separate call or `finalize: true`):**

```json
{
  "schema_version": 1,
  "finalize": true,
  "idempotency_key": "uuid"
}
```

**Response on unmapped line:** `422` `{ "code": "UNMAPPED_ORDER_LINE", "retryable": false, "lines": ["uuid"] }`

Finalize uses **EXISTING** `finalizeSalesDocument` — all lines must have `ACTIVE` product mapping.

---

#### WEBHOOK · BB-INT-042 · Billing Baba → Nazdikwala — **PROPOSED**

**Route (NW):** `POST /v1/webhooks/billing-baba/orders`  
**Events:** `sync.invoice.created`, `billing_baba.online_order.status_updated`

**Invoice created data:**

```json
{
  "nazdikwala_order_id": "uuid",
  "online_order_id": "uuid",
  "billing_baba_sales_document_id": "uuid",
  "document_number": "INV-...",
  "invoice_status": "finalized"
}
```

---

#### NW-INT-043 · `GET /v1/vendors/me/orders/{orderId}/billing-baba` — **PROPOSED**

Poll fallback when webhook fails. Idempotent read.

---

#### NW-INT-044 · `PATCH /v1/vendors/me/orders/{orderId}/billing-baba` — **PROPOSED**

Internal update from webhook processor (not public client).

---

### Order / invoice status mapping (freeze required)

| NW `order_status` | BB `online_orders.status` | Notes |
|-------------------|---------------------------|-------|
| `PENDING_VENDOR_ACCEPTANCE` | `pending` | Webhook on create |
| `CONFIRMED`+ | `accepted` | After BB accept |
| `CANCELLED`/`REJECTED`/`EXPIRED` | `rejected` | Terminal marketplace cancel |
| Invoice finalized (NW view) | `completed` | `sales_document_id` set |
| Invoice finalized | `completed` | `sales_document_id` set |

---

### Payments — reference only (Phase 1)

#### NW-INT-050 · Payment reference in callbacks — **PROPOSED**

Include `payment_reference` in order payload and invoice webhook. BB must **not** record duplicate gateway capture.

#### NW-INT-051 · Settlement reconciliation — **BLOCKED** (Phase 2)

No implementable schema until NW `settlements` + ledger workflows are production-ready.

---

### Integration events and retry

#### NW-INT-060 · `GET /v1/vendors/me/integrations/billing-baba/events` — **PROPOSED**

**Query:** `cursor`, `status=failed|pending`

#### NW-INT-061 · `POST .../events/{eventId}/retry` — **PROPOSED**

**Idempotency-Key** required. Only when `retryable: true`.

#### BB-INT-060 · `GET /api/v1/integrations/nazdikwala/events` — **PROPOSED**

Mirror for BB operators.

---

### Integration health

See NW-INT-002b and BB-INT-003.

---

### Bidirectional sync and reconciliation (**PROPOSED**)

#### SYNC-001 · Initial reconcile on link complete

**Triggered automatically** by `BB-INT-002` / `NW-INT-003` success — not a user-facing button.

**Internal:** creates `integration_sync_runs` `run_type=INITIAL_RECONCILE`, emits `sync.reconcile.progress` webhooks to both sides.

---

#### SYNC-002 · `GET /v1/vendors/me/integrations/billing-baba/reconciliation` — **PROPOSED**

**Auth:** Bearer vendor

**Response:** Reconciliation status v1 JSON (see schema above).

**BB mirror:** `GET /api/v1/integrations/nazdikwala/reconciliation`

---

#### SYNC-003 · `GET .../entity-mappings` — **PROPOSED**

**Query:** `entity_type`, `mapping_status`, `cursor`, `limit`

**Response:**

```json
{
  "schema_version": 1,
  "data": [
    {
      "entity_mapping_id": "uuid",
      "entity_type": "PRODUCT_ITEM",
      "billing_baba_item_id": "uuid",
      "nazdikwala_product_id": "uuid",
      "mapping_status": "ACTIVE",
      "match_method": "BARCODE_EXACT",
      "pricing": {
        "marketplace_pricing_source_override": null,
        "effective_marketplace_pricing_source": "BILLING_BABA",
        "bb_sale_price": "100.0000",
        "nw_marketplace_price": "100.00"
      }
    }
  ],
  "next_cursor": "string"
}
```

**BB mirror:** `GET /api/v1/integrations/nazdikwala/entity-mappings`

---

#### SYNC-004 · `PATCH .../entity-mappings/{entityMappingId}` — **PROPOSED**

Manual conflict resolution: set `mapping_status`, bind IDs, product pricing override (B1.1).

**Pricing body (optional):**

```json
{
  "schema_version": 1,
  "mapping_status": "ACTIVE",
  "pricing": {
    "marketplace_pricing_source_override": null
  },
  "idempotency_key": "uuid"
}
```

`marketplace_pricing_source_override: null` clears override (inherit business default). Change enqueues single-product `PRICE_POLICY_RECONCILE` when effective source changes.

**Errors:** `400 INVALID_PRICING_SOURCE`

---

#### SYNC-021 · `POST .../pricing/reconcile` — **PROPOSED** (B1.1)

**Auth:** Bearer · **Idempotency-Key** required.

Retry or operator-triggered resume for `PRICE_POLICY_RECONCILE` runs (by `sync_run_id` or implicit latest for integration).

**Request:**

```json
{
  "schema_version": 1,
  "scope": "INHERIT_DEFAULT_ONLY",
  "entity_mapping_id": "uuid-or-null",
  "idempotency_key": "uuid"
}
```

| `scope` | Meaning |
|---------|---------|
| `INHERIT_DEFAULT_ONLY` | Mappings with `override = null` only |
| `SINGLE_MAPPING` | Requires `entity_mapping_id` |

**Response:** reconciliation status v1 fragment + `sync_run_id`.

**Idempotent:** no-op when target listing prices already match policy-derived values.

---

#### SYNC-010 · `POST /v1/webhooks/billing-baba` — **PROPOSED** (inbound to NW)

**Auth:** Partner-HMAC v1  
**Body:** Sync event envelope v1 (entity_change schema) or reconciliation status v1  
**Response:** `202` `{ "accepted": true, "status": "APPLIED|SKIPPED_ECHO" }`

**BB inbound mirror:** `POST /api/v1/webhooks/nazdikwala` (order + entity events)

---

#### SYNC-011 · `GET .../sync/cursor` — **PROPOSED**

Incremental pull fallback when webhook delivery fails.

**Query:** `entity_type`, `since`, `cursor`

**Response:** `{ "events": [ ...entity change v1 ], "next_cursor": "..." }`

---

#### SYNC-020 · Product sync

Implemented via `sync.product_item.*` events (not separate REST CRUD). **B1.1:** price fields obey `effective_marketplace_pricing_source` (see sync event envelope). Optional read:

`GET /api/v1/integrations/nazdikwala/catalog/items/{itemId}` / NW mirror for debug.

---

#### SYNC-030 · Inventory

| Event | Description |
|-------|-------------|
| `sync.inventory.movement_recorded` | BB movement applied; NW adjusts derived availability |
| `sync.inventory.availability` | BB → NW `availability signal v1` |

**NW → BB movement intent** (e.g. reservation consume):

```json
{
  "event_type": "sync.inventory.movement_intent_requested",
  "data": {
    "movement_intent_id": "uuid",
    "movement_type": "sale",
    "quantity": "2.0000",
    "unit_name": "piece",
    "billing_baba_item_id": "uuid",
    "reference_type": "nazdikwala_order",
    "reference_id": "uuid"
  }
}
```

BB applies via domain movement service — **does not** accept raw NW quantity overwrite.

---

#### SYNC-040 · Media

`sync.media.updated` with `integration_media_mappings` ids. **B6:** default `replication_mode: HYBRID` (REFERENCE → COPY fallback). Binary via presigned flows on each platform (**PROPOSED**).

---

#### SYNC-050 · Invoice reference (BB → NW)

Uses `sync.invoice.created` (BB-INT-042) plus **PROPOSED** read:

`GET /v1/vendors/me/orders/{orderId}/billing-baba` (NW-INT-043) — extended with historical invoice list.

---

#### SYNC-060 · Conflicts

`GET .../conflicts?status=OPEN` — **PROPOSED**  
`POST .../conflicts/{id}/resolve` — body `{ resolution: "RESOLVED_BB|RESOLVED_NW|IGNORED", note }`

---

#### SYNC-070 · Reconnect

`POST .../reconnect` after `DISCONNECTED` — **PROPOSED**  
Reuses `integration_id`; starts `sync_run` `run_type=RECONNECT`; does not delete mappings.

---

## Lifecycle and failure recovery

| Scenario | Behavior |
|----------|----------|
| Duplicate order webhook | BB dedupe `event_id` + unique external order; return same `online_order_id` |
| Unmapped product line | `422 UNMAPPED_ORDER_LINE` on finalize; accept allowed |
| Finalize failure | `online_orders` stays `accepted`, `last_error`; retry with same idempotency |
| Invoice created, NW callback fails | BB `integration_events` outbound retry; NW poll NW-INT-043 |
| Cancel before accept | NW cancel → webhook `order.cancelled` → release reservations |
| Cancel after invoice | **DEFERRED** Phase 2 credit note / void sync |
| One NW order → one BB invoice | Enforce unique `sales_document_id` per `external_order_id` |
| Echo / sync loop | Skip when `echo_suppress_key` seen or revision stale |
| Reconcile chunk failure | Resume from `integration_reconciliation_checkpoints` |
| BB offline change | **B10:** mutation ack → server row → integration worker → NW webhook |
| Disconnect | Mappings retained; events rejected with `INTEGRATION_DISCONNECTED` |
| Reconnect | `SYNC-070` + diff reconcile |

---

## Mock fixtures (UI / Himanshu)

Use **static JSON fixtures** (same schemas), returned as `200` from local mock layer — not HTTP `501`.

Fixtures: `fixture-link-connected.json`, `fixture-reconciliation-in-progress.json`, `fixture-sync-product-item-updated.json`, `fixture-order-payload-v1.json`, `fixture-entity-mappings.json`, `fixture-integration-health-ok.json`, `fixture-sync-conflict-open.json`.

Wire mocks to contract IDs above (`NW-INT-*`, `BB-INT-*`).

---

## Contract IDs index

| ID | Summary |
|----|---------|
| NW-INT-001–003 | Link stub / status / complete |
| BB-INT-001–003 | Link initiate / complete / status |
| NW/BB-INT-011–012 | Disconnect / rotate |
| BB-INT-020–023 | Catalog export / webhooks |
| NW-INT-020–022 | Operator import / links (020 secondary to SYNC-001) |
| BB/NW-INT-030–032 | Availability / reservations |
| NW-INT-040 / BB-INT-040–042 | Order webhooks & online orders |
| NW-INT-043–044 | Order BB refs |
| NW-INT-050–051 | Payment ref / settlement blocked |
| NW/BB-INT-060–061 | Event retry |
| SYNC-001–004 | Auto reconcile, status, entity mappings |
| SYNC-010–011 | Entity webhooks, cursor pull |
| SYNC-020–050 | Product, inventory, media, invoice refs |
| SYNC-021 | Price policy reconcile |
| SYNC-060–070 | Conflicts, reconnect |
| NW-INT-002c | Marketplace pricing default settings |

---

## Source references

- Implemented stub: `backend/src/services/platform.service.ts`, `backend/src/routes/v1.routes.ts`
- Orders: `backend/src/services/order.service.ts`, `backend/src/db/schema/orders.ts`
- Idempotency: `backend/src/db/schema/orders.ts` (`idempotency_keys`)
- Vendor integrations: `backend/src/db/schema/platform.ts`
