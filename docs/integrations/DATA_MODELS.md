# Billing Baba × NazdikWala — Data Models

```yaml
integration_contract_version: "2026-11-09.5"
```

**Mirrors:** `billing-baba/docs/integrations/DATA_MODELS.md` (byte-identical contract; only footer implementation paths may differ).

**Legends:** **EXISTING** · **PROPOSED** · **DOCUMENTED** (not in code)

**Canonical mapping:** `integration_entity_mappings` only. `product_integration_links` was never shipped — do not add a parallel mapping table.

---

## Canonical enums (contract v4)

### `integration_entity_type` (PROPOSED)

| Value | BB entity | NW entity | In v4 scope |
|-------|-----------|-----------|-------------|
| `PRODUCT_ITEM` | `items.id` | `products.id` | **Yes** |
| `ORDER` | `online_orders` / ref | `orders.id` | **Yes** |
| `INVOICE_REF` | `sales_documents.id` | NW invoice ref row | **Yes** |
| `MEDIA_ASSET` | `media_assets.id` | `media_assets` or URL epoch | **Yes** (via `integration_media_mappings`) |
| `PARTY_CUSTOMER` | `parties.id` | order customer / NW profile ref | **Yes** (limited fields — see README B9) |
| `CATEGORY` | `categories.id` | `categories.id` | **OUT_OF_SCOPE v4** — local categories only |

### `integration_mapping_status`

`PENDING` | `ACTIVE` | `UNMAPPED` | `CONFLICT` | `DISABLED` | `ARCHIVED`

### `integration_match_method`

`BARCODE_EXACT` | `SKU_EXACT` | `PHONE_E164_EXACT` | `MANUAL` | `RECONCILE_CREATE_PEER` | `REJECTED_AMBIGUOUS`

**Safety:** Name, email, image URL alone **cannot** auto-merge.

### `marketplace_godown_policy` (PROPOSED on `business_integrations.settings`)

| Value | Availability calculation |
|-------|---------------------------|
| `SUM_ALL_GODOWNS` | Sum `stock_levels.quantity` for item across all non-archived godowns (default) |
| `SINGLE_GODOWN` | Sum for `default_marketplace_godown_id` only |
| `INCLUDE_LIST` | Sum godowns listed in `marketplace_godown_ids` |

NW never stores godown rows — only receives aggregated `available_to_sell_quantity`.

### `media_replication_mode`

`REFERENCE` | `COPY` | `HYBRID` (canonical default — see README B6)

### `marketplace_pricing_source` (B1.1)

`BILLING_BABA` | `NAZDIKWALA`

Used for `default_marketplace_pricing_source` and optional `marketplace_pricing_source_override`.

---

## Variant and unit identity (B2, B4)

| Concept | Rule |
|---------|------|
| Stock identity | One BB `items.id` (base_unit + `item_units` conversions **EXISTING**) |
| Marketplace listing | One NW `products.id` per `PRODUCT_ITEM` mapping |
| NW variants | **No variant table in NW today** — multi-SKU shops use **multiple** `PRODUCT_ITEM` mappings (one BB item each) |
| `quantity_label` (NW) | Display/merchandising only — **not** a unit conversion key |
| Canonical movement qty | BB **base_unit** quantity as `NUMERIC(18,4)` |
| Alternate units | BB `item_units.conversion_factor` → base; synced in mapping `metadata.unit_conversions[]` |

**`metadata.unit_conversions[]` (PROPOSED shape):**

```json
[
  { "unit_name": "piece", "factor_to_base": "1.0000", "is_base": true },
  { "unit_name": "box", "factor_to_base": "12.0000", "is_base": false }
]
```

Intents with unknown `unit_name` → reject (`UNIT_NOT_MAPPED`). No inference from labels. No silent rounding beyond 4 dp (reject `QUANTITY_PRECISION`).

---

## Pricing policy and mapping metadata (B1, B1.1)

### Integration settings (PROPOSED)

Stored on BB `business_integrations.settings` and NW `vendor_integrations.settings` (mirror values for same `integration_id`):

| Key | Type | Default |
|-----|------|---------|
| `default_marketplace_pricing_source` | `marketplace_pricing_source` | `BILLING_BABA` |

**Backward compatibility:** missing key → treat as `BILLING_BABA` (matches pre-v5 contract behavior).

### Per-product (`integration_entity_mappings.metadata.pricing`)

| Key | Type | Notes |
|-----|------|-------|
| `marketplace_pricing_source_override` | `marketplace_pricing_source` \| `null` | `null` = inherit business default |
| `effective_marketplace_pricing_source` | `marketplace_pricing_source` | Denormalized cache: `override ?? default` (updated on policy change) |
| `bb_sale_price` | money string | Last known BB canonical (read-only from BB) |
| `bb_mrp` | money string | Optional display sync |
| `nw_marketplace_price` | decimal string | Last known NW listing |
| `last_bb_price_revision` | text | BB revision token |
| `last_nw_price_revision` | text | NW revision token |
| `last_price_sync_at` | ISO-8601 | Optional |

**Resolution (normative):**

```text
effective_source = marketplace_pricing_source_override ?? default_marketplace_pricing_source
```

| `effective_source` | Who may update NW `products.price` via integration |
|--------------------|-----------------------------------------------------|
| `BILLING_BABA` | BB-originated `sync.product_item.*` (`PRICE_SYNC` only) |
| `NAZDIKWALA` | NW app/API only; BB events must not patch listing price |

BB `items.sale_price` is **never** updated from NW.

BB `item_tier_prices`, `purchase_price`, `item_price_history` — **OUT_OF_SCOPE**.

### Reconcile run type (PROPOSED)

`integration_sync_runs.run_type` adds `PRICE_POLICY_RECONCILE` — scoped cursor per `entity_mapping_id` or inherit-only filter.

---

## Idempotency and responsibilities

| Mechanism | System | Responsibility |
|-----------|--------|----------------|
| `uq_online_orders_business_external` | BB EXISTING | One `online_orders` per NW `orders.id` |
| `idempotency_keys` | NW EXISTING | REST mutations |
| `integration_events` | Both PROPOSED | Dedup by `(integration_id, event_id)` |
| `integration_sync_runs` | Both PROPOSED | Background reconcile |
| `integration_reconciliation_checkpoints` | Both PROPOSED | Resume progress |
| `sync_command_acks` / `sync_mutation_acks` | BB EXISTING | Client offline replay — integration **waits** for committed server rows |
| `integration_entity_mappings` | Both PROPOSED | Canonical cross-platform identity |
| `integration_media_mappings` | Both PROPOSED | Gallery + HYBRID replication |
| `movement_intent_id` | Both PROPOSED | Unique per integration for NW → BB intents |

---

## Loop prevention (normative)

| Field | Rule |
|-------|------|
| `event_id` | Unique per sender; duplicate → ack without re-apply |
| `idempotency_key` | HTTP replay; separate from `event_id` |
| `origin_system` | `BILLING_BABA` \| `NAZDIKWALA` |
| `origin_revision` | Opaque monotonic per origin entity — **not** wall-clock alone |
| `causation_event_id` | Prior event if echo |
| `echo_suppress_key` | `sha256(integration_id \| entity_type \| entity_mapping_id \| origin_system \| origin_revision \| change_kind)` |

**Apply decision:** Unchanged from v3 — see steps 1–5 in prior contract; stale → `STALE_REVISION`.

**Offline (B10):** Integration worker reads **server-committed** entity rows (post client sync mutation). Local-only rows do not emit outbound integration events until cloud ack.

---

## `integration_entity_mappings` — **PROPOSED**

Same columns as v3 plus pricing/unit metadata documented above. Unique constraints unchanged. Lifecycle: disconnect `DISABLED`; reconnect reuse; new tenant → new `integration_id`.

---

## `integration_media_mappings` — **PROPOSED**

Default `replication_mode: HYBRID`. Decision algorithm in README B6.

---

## Inventory (B3, B4, B10)

| Layer | Authority |
|-------|-----------|
| `stock_levels` / godowns | BB **EXISTING** |
| `inventory_movements` | BB **EXISTING** — append-only ledger |
| NW `inventory.quantity` | Display cache from `sync.inventory.availability` |
| NW reservations | NW-only until consume → `movement_intent_requested` |

**Availability formula (NW-facing):**

```text
available_to_sell =
  aggregate_BB_stock(policy)
  - NW_active_reservations_for_product   // NW subtracts locally from propagated signal
```

BB does not model NW marketplace reservations in v4.

---

## Party mapping (B9)

`PARTY_CUSTOMER` mappings link BB `parties.id` ↔ NW stable customer ref (`metadata.nw_customer_ref` = phone hash or NW user id).

Synced fields (bidirectional when mapped): `display_name`, primary `phone_e164`, `email` (optional).  
**Not synced:** BB `party_links`, visits, credit limits; NW marketing attributes.  
Order `customer_snapshot` on NW orders remains **immutable** regardless of party mapping.

Auto-match: `PHONE_E164_EXACT` only (BB `uq_parties_business_mobile_active` pattern).

---

## Billing Baba — EXISTING (reference)

| Artifact | Path |
|----------|------|
| `online_orders` | `apps/api/src/db/schema/sync/tables.ts` |
| `items`, `item_units`, `inventory_movements`, `stock_levels`, `godowns` | `apps/api/src/db/schema/inventory/tables.ts` |
| `media_assets` | `apps/api/src/db/schema/storage/tables.ts` |
| `parties` | `apps/api/src/db/schema/crm/tables.ts` |
| `sales_documents` | `apps/api/src/db/schema/sales/tables.ts` |
| `sync_command_acks`, `sync_mutation_acks` | `apps/api/src/db/schema/sync/tables.ts` |
| Finalize | `apps/api/src/modules/sales/sales-finalize.service.ts` |

**PROPOSED:** `business_integrations`, integration tables, `settings.marketplace_godown_policy`.

---

## Nazdikwala — EXISTING (reference)

| Artifact | Path |
|----------|------|
| `vendor_integrations` | `backend/src/db/schema/platform.ts` |
| `products`, `inventory` | `backend/src/db/schema/catalog.ts` |
| `orders`, lines snapshots | `backend/src/db/schema/orders.ts` |
| `media_assets` | `backend/src/db/schema/media.ts` |
| Connect/status | `backend/src/services/platform.service.ts` (**IMPLEMENTED** stub) |

---

## Implementation status

| Model | BB | NW |
|-------|----|----|
| Integration tables (NW partner creds, idempotency, audit) | — | **EXISTING** (migration 0032) |
| Integration tables (BB business_integrations, challenges) | **EXISTING** | — |
| `online_orders` | EXISTING | — |
| `vendor_integrations` | — | EXISTING |

Contract **documented** — not implemented unless marked EXISTING.
