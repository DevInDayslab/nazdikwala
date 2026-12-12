# Billing Baba ↔ Nazdikwala — Railway deploy gap (catalog import)

**Last synced with BB investigation:** 2026-11-15  
**BB fix commit:** `62ae8d37` on `feature/integration-testing`  
**BB production IaC default branch:** `develop` (`apps/api/.railway/railway.ts`)

## Symptom (Gloxal vendor app)

Integrations → Billing Baba → **Resync** fails catalog load. Snackbar references Billing Baba catalog API / GET body handling (Nazdikwala maps BB’s generic 500 *“An unexpected error occurred”*).

## Root cause (Billing Baba)

Partner **`GET /api/v1/integrations/nazdikwala/catalog/items`** (empty body, partner HMAC) hit a **`preParsing` hook** that iterated `payload` when it was `null` on real HTTP GET → unhandled 500.

Fixed on **`feature/integration-testing`** via `captureIntegrationRawBody()` (`integration-raw-body.ts`).

Full BB-side brief: `billing-baba/docs/integrations/NAZDIKWALA_CATALOG_GET_500_AI_BRIEF.md`

## Deploy gap

| Branch | Catalog routes | Raw-body GET fix | Typical Nazdikwala symptom |
|--------|----------------|------------------|----------------------------|
| `develop` (Railway IaC default) | **Missing** (4 commits behind integration branch) | No | **404** on catalog (if NW calls catalog) |
| Integration branch **with** routes, **without** `62ae8d37` | Yes | No | **500** / “unexpected error occurred” |
| `feature/integration-testing` @ **`62ae8d37`** | Yes | Yes | **200** catalog when linked |

**Observed prod behavior (500 + catalog error copy)** implies the API behind `BILLING_BABA_API_BASE_URL` has catalog routes but **not** the raw-body fix — e.g. Railway branch override, manual deploy, or an intermediate build — **not** plain `develop` without routes.

## Nazdikwala requirements (unchanged)

On Railway **Nazdikwala API** (`backend-production-*`):

- `BILLING_BABA_API_BASE_URL` must include `/api/v1` (example host: `https://billing-baba-production-6b5e.up.railway.app/api/v1`).
- Bilateral platform + partner secrets and integration encryption key as in `backend/.env.example`.

Vendor app prod API: `apps/vendor-app/assets/config/device.json` → Nazdikwala backend.

## Release checklist (cross-repo)

1. **Billing Baba:** Merge `feature/integration-testing` → `develop` (or point `billing-baba-api` Railway source at the integration branch for a hotfix), **deploy** `billing-baba-api`.
2. **Verify BB:** `bun test tests/unit/integration-raw-body.test.ts`; optional `nazdikwala-catalog.integration.test.ts` with healthy Postgres.
3. **Smoke:** Partner GET `.../integrations/nazdikwala/catalog/items?limit=10` with empty body HMAC → **200**.
4. **Gloxal vendor:** Integrations → Resync → import dialog or “catalog up to date”.

## Nazdikwala repo status

Import-candidates + catalog import + vendor UI are on Nazdikwala backend/app; **blocked only** until Billing Baba production serves fixed catalog GET.