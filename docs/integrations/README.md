# Billing Baba × NazdikWala Integration

```yaml
integration_contract_version: "2026-11-09.5"
contract_freeze_status: FROZEN
freeze_scope: "Architecture, event/API semantics, B1–B10, and hybrid marketplace pricing (B1.1)"
implementation_status: PROPOSED
pricing_policy_status: DOCUMENTED
```

**This repository:** Nazdikwala — `backend/src/`, `apps/vendor-app/`, `apps/vendor-web/`.

**Sibling:** `billing-baba/docs/integrations/` (same version and enums).

| Doc | Role |
|-----|------|
| [DATA_MODELS.md](./DATA_MODELS.md) | Canonical tables and enums |
| [API_CONTRACTS.md](./API_CONTRACTS.md) | IDs, paths, payloads |
| [IMPLEMENTATION_STATUS.md](./IMPLEMENTATION_STATUS.md) | **Code vs contract** — routes, phases, gaps, BB parity |
| README | SoT, decisions, acceptance criteria |

**Implementation truth:** See [IMPLEMENTATION_STATUS.md](./IMPLEMENTATION_STATUS.md). Frozen yaml above is planning metadata; NW backend includes Phases A–D (migrations `0031`–`0037`) beyond connect/status alone.

---

## Overview

Bidirectional integration: one BB `business` ↔ one NW `vendor`. Automatic reconcile on link/reconnect; continuous signed events. Marketplace **order → invoice** retained.

---

## Decision register (B1–B10) — resolved in v4

| ID | Status | Decision (summary) |
|----|--------|---------------------|
| **B1** | **RESOLVED** (+ **B1.1 v5**) | BB owns canonical `sale_price`/GST; configurable **effective marketplace price source** (`BILLING_BABA` \| `NAZDIKWALA`) per business + per-product override; NW never overwrites BB canonical price; order snapshots immutable |
| **B2** | **RESOLVED** | One `PRODUCT_ITEM` = one BB `items.id` ↔ one NW `products.id`; no NW variant table — multi-SKU = multiple mappings |
| **B3** | **RESOLVED** | BB owns godowns, ledger, per-godown stock; NW gets `available_to_sell` aggregate only (`SUM_ALL_GODOWNS` default) |
| **B4** | **RESOLVED** | Quantities in BB `base_unit`; conversions only via BB `item_units` mirrored in mapping metadata; reject unmapped units |
| **B5** | **DEFERRED** | No category entity sync in v4; local `category_id` per platform; **Phase 4** optional `CATEGORY` mapping |
| **B6** | **RESOLVED** | **HYBRID** media (REFERENCE when peer-authenticated fetch works; else COPY) |
| **B7** | **RESOLVED** | Invoice finalize **blocked** if any line `mapping_status != ACTIVE`; accept allowed with unmapped lines |
| **B8** | **RESOLVED** | **Manual** BB accept + operator finalize (`finalize: false` default); matches `online_orders` **EXISTING** statuses |
| **B9** | **RESOLVED** (partial) | Limited `PARTY_CUSTOMER` sync (name, phone, email); snapshots immutable; auto-match phone E.164 only |
| **B10** | **RESOLVED** | Integration events only after BB **server-committed** rows; respects `sync_mutation_acks`; no blind overwrite |

| ID | Status | Notes |
|----|--------|-------|
| Settlement | **BLOCKED** | Phase 2 (unchanged) |
| BB `item_tier_prices` | **OUT_OF_SCOPE** | v4 |
| Godown detail API for NW | **OUT_OF_SCOPE** | v4 |
| NW native product variants | **DEFERRED** | Phase 4 when/if schema exists |

**Freeze note:** Technical contract is **FROZEN** for implementation planning. This does **not** mean code is shipped or PM/legal sign-off on commercial pricing policy is recorded here.

---

## B1 — Canonical price ownership (unchanged in v5)

| Field / concern | Authority | Notes |
|-----------------|-----------|-------|
| BB `items.sale_price` | **Billing Baba** | Canonical business selling price — **never** written by NW sync |
| BB `items.mrp`, `default_tax_rate`, `hsn_code` | **BB** | Invoice/GST authority |
| BB `purchase_price`, `item_tier_prices`, `item_price_history` | **BB** | Not mirrored |
| NW `products.price` | **Nazdikwala** | Marketplace **listing** price (display/checkout catalog) |
| NW promotions, coupons, platform fees | **NW** | Never overwrite BB prices |
| Order line `unit_price_minor`, `mrp` | **NW snapshot** | Immutable after order place |

## B1.1 — Hybrid marketplace pricing policy (v5, **DOCUMENTED** — not implemented)

Merchants choose **which source drives marketplace listing price updates** while BB canonical price remains independent.

### Pricing sources

| Source | Marketplace list behavior | BB `sale_price` |
|--------|---------------------------|-----------------|
| `BILLING_BABA` | NW `products.price` follows BB `sale_price` (synced) | Authoritative; changes propagate when effective |
| `NAZDIKWALA` | NW `products.price` edited on NW only | Unchanged by NW listing edits or NW-originated sync |

### Policy fields (**PROPOSED**)

| Field | Location | Values |
|-------|----------|--------|
| `default_marketplace_pricing_source` | `business_integrations.settings` (BB) + `vendor_integrations.settings` (NW) | `BILLING_BABA` (default on connect) \| `NAZDIKWALA` |
| `marketplace_pricing_source_override` | `integration_entity_mappings.metadata.pricing` | `null` (inherit) \| `BILLING_BABA` \| `NAZDIKWALA` |

**Effective source (per product):**

```text
effective_source = marketplace_pricing_source_override ?? default_marketplace_pricing_source
```

### Synchronization rules

| `effective_source` | BB `sale_price` changes | NW `products.price` changes |
|--------------------|-------------------------|----------------------------|
| `BILLING_BABA` | Emit `sync.product_item.updated` → update NW listing if value differs (idempotent) | Must **not** echo back to BB; optional local-only revision |
| `NAZDIKWALA` | **No** NW listing overwrite | NW events update listing only; BB untouched |

- Reuse v4 `echo_suppress_key`, `origin_revision`, `STALE_REVISION`.
- `change_kind` for price: `PRICE_SYNC` vs `PRICE_LOCAL` in event `data`.
- Skip write when listing price already equals target (no noisy updates).

### Policy change reconciliation

| Trigger | Scope | Behavior |
|---------|-------|----------|
| Business default change | Products with `override = null` only | `integration_sync_runs.run_type = PRICE_POLICY_RECONCILE`; resumable checkpoints |
| Product override change | That mapping only | Single-product reconcile |
| Override products | Unaffected by business default change | Explicit |

Switching default or override **must not** silently mass-overwrite without reconcile job; UI may show prior price until job completes (sync icon `Syncing`).

### Financial integrity

- Existing orders / invoice lines: **never** rewritten by policy or catalog sync.
- Invoice finalize: unchanged (B7/B8).

### UI (Nazdikwala — **PROPOSED**)

**Integration settings:** radio — Default marketplace pricing: Billing Baba prices \| Nazdikwala prices (short help text per README).

**Product create/edit:** Marketplace pricing source — Inherit \| Billing Baba \| Nazdikwala; show **effective source** + current listing price + compact sync icon (no extra badges).

### Pricing policy test matrix (acceptance when implemented)

See criteria 31–38 (v4) and **39–53** below.

**Persistence (minimum):** JSON `settings` / `metadata.pricing` per [DATA_MODELS](./DATA_MODELS.md); APIs **NW-INT-002c**, **BB-INT-002c**, **SYNC-004**, **SYNC-021** per [API_CONTRACTS](./API_CONTRACTS.md).

---

## B2 — Variants and units

- **Stock SKU** = BB `items.id` with `base_unit` + optional `item_units` rows (**EXISTING**).
- **Listing** = NW `products` (no variant child table **EXISTING**).
- **Rule:** Do not map one NW product to multiple BB items. Each sellable SKU that needs independent stock → separate BB item → separate NW product after reconcile.
- **`quantity_label`:** UX string only; map selling unit via explicit `unit_name` on orders/intents.

**Deferred:** If NW adds variants later, Phase 4 spec for `PRODUCT_ITEM` children — not v4.

---

## B3 — Godowns and availability

BB **EXISTING:** `godowns`, `stock_levels`, `inventory_movements`.

| Signal | Semantics |
|--------|-----------|
| `available_to_sell_quantity` | Aggregated per `marketplace_godown_policy` (default `SUM_ALL_GODOWNS`) |
| `reserved_quantity` | NW marketplace reservations (NW-side subtract from displayed availability) |
| Godown names/IDs | Not exposed to NW in v4 |

NW must not PATCH BB stock balances. Only `sync.inventory.movement_intent_requested` → BB ledger → `sync.inventory.availability`.

---

## B4 — Unit conversion

- **SoT:** BB `items.base_unit` + `item_units.conversion_factor` (**EXISTING**).
- **Examples:** 1 kg = 1000 g only when `item_units` defines it; 1 box = N pieces only with explicit factor.
- **Movement intent:** `{ unit_name, quantity }` → convert to base; else `422 UNIT_NOT_MAPPED`.
- **Orders:** Lines carry `unit_name` + `quantity_label` (display); invoice qty in BB base unit after conversion.

---

## B5 — Categories

**DEFERRED** entity sync. Products keep independent `category_id` / `catalog_section_id` on NW and `category_id` on BB. Reconcile does not auto-map platform merchandising trees.

---

## B6 — Media (HYBRID)

| Step | Rule |
|------|------|
| 1 | Try **REFERENCE** via `storage_key` + partner presigned fetch |
| 2 | If 401/403/expired/missing → **COPY** to peer bucket |
| 3 | Gallery order via `integration_media_mappings.gallery_sort_order` |
| 4 | Reconcile backfill runs `MEDIA` phase; re-verify on reconnect |

BB `media_assets` + `item_images` (**EXISTING**); NW `media_assets` + product URLs (**EXISTING**).

---

## B7 — Unmapped order lines

| Stage | Behavior |
|-------|----------|
| Webhook ingest | Create `online_orders` `pending`; lines may be `UNMAPPED` |
| Accept (`PATCH` status `accepted`) | **Allowed** with unmapped lines; payload retained |
| Finalize invoice | **`422 UNMAPPED_ORDER_LINE`** if any line lacks `ACTIVE` mapping + BB item |
| Recovery | Operator maps product (`SYNC-004`) → retry finalize with same idempotency |

No silent line drops. No auto-create BB items on finalize without `RECONCILE_CREATE_PEER` policy in reconcile (not at finalize).

---

## B8 — Acceptance and invoice

| Step | Default |
|------|---------|
| NW order placed | Webhook → BB `online_orders.pending` |
| Vendor accept | **Manual** BB-INT-041 `status: accepted`, `finalize: false` |
| Invoice | Operator creates/finalizes sales document via **EXISTING** `finalizeSalesDocument` — **PROPOSED** HTTP wrapper |
| Duplicate guard | One `sales_document_id` per `external_order_id` |
| Cancel before accept | NW cancel → BB `rejected` |
| Cancel after invoice | Credit note / void — **DEFERRED** workflow detail Phase 2+ |

---

## B9 — Customers and parties

| In v4 | Out of v4 |
|-------|-----------|
| `PARTY_CUSTOMER` mapping + `sync.party.*` for name, phone, email | Credit, visits, party_links |
| Optional BB `party_id` on accept if `PHONE_E164_EXACT` match | Merge on name only |
| Immutable `customer_snapshot` on orders | Full CRM bidirectional history |

---

## B10 — Offline and ordering

```text
BB client local write
  → Drift + outbound sync mutation
  → BB API commit (mutation_id ack)
  → integration_worker (server row revision)
  → NW webhook
```

- No integration shortcut around ledger.
- Stale `origin_revision` → `STALE_REVISION`, not LWW-by-timestamp.
- Reconcile queues live events as `DEFERRED`; merges after checkpoint by revision.

---

## Field-level source of truth (summary)

See B1–B9 tables. Products: name/description **BLOCKING** split by field ownership in conflicts API (`SYNC-060`). Inventory: BB ledger. Orders: NW. Invoices: BB.

---

## Disconnect / reconnect / UI

Unchanged from v3: mappings preserved on disconnect; `SYNC-070` reconnect diff; peer logo + sync icon states.

---

## Acceptance criteria (v4)

1–30 from v3 remain, plus:

31. NW `products.price` change never alters BB `sale_price`.  
32. BB `sale_price` change propagates to NW **only** when `effective_source = BILLING_BABA`.  
33. Order line snapshots unchanged when catalog price or policy changes later.  
39. Business default `BILLING_BABA` — new links default accordingly.  
40. Business default `NAZDIKWALA` — persisted and honored.  
41. Product override `BILLING_BABA` — BB drives listing even if business default is NW.  
42. Product override `NAZDIKWALA` — NW local listing even if business default is BB.  
43. Override `null` inherits business default.  
44–45. Criteria 32 + opposite (BB change does not touch NW when `NAZDIKWALA` effective).  
46. Business default change reconciles inherited products only.  
47. Override change reconciles one product.  
48. Duplicate price events — no duplicate writes / loops.  
49. Concurrent price updates — revision + conflict rules.  
50–53. Orders/invoices unchanged; backward compatible mappings; invalid source enum rejected.  
34. Finalize with unmapped line returns `UNMAPPED_ORDER_LINE`.  
35. Movement intent with bad `unit_name` returns `UNIT_NOT_MAPPED`.  
36. Availability uses configured godown policy, not godown dump.  
37. Party auto-link only on E.164 phone match.  
38. Offline BB sale emits NW availability only after server movement committed.  

---

## Team ownership

Ishu (BB), Saksham (NW workers), Himanshu (UI).

---

## Verify both repos

`integration_contract_version: 2026-11-09.5`, `contract_freeze_status: FROZEN`, identical canonical sections in `DATA_MODELS.md` and `API_CONTRACTS.md`.
