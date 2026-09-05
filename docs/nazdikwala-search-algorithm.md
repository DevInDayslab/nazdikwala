# Nazdikwala — Discovery & Search Algorithm (Arpit's scope)

Implements `GET /v1/discovery` and the Home/Shops-feed rails. Two stages: **eligibility filter** (hard cutoffs) → **ranking** (scoring + the 10-seller pooling rule). Do both in the query layer — don't pull everything into app code and sort in memory.

---

## Stage 1 — eligibility (hard filter)

```sql
WHERE vendor.verification_status = 'VERIFIED'
  AND vendor.operational_status IN ('OPEN', 'BUSY')   -- exclude CLOSED
  AND (:category IS NULL OR vendor.category_id = :category)
  AND (:lateNight IS NULL OR vendor.is_late_night = true)
  AND distance(vendor.lat, vendor.lng, :userLat, :userLng) <= :radiusMeters
```

**Distance**: bounding-box first (cheap index-friendly filter on lat/lng ranges), then haversine on the surviving rows for exact distance + final sort. Don't reach for PostGIS — not needed at this scale, per the architecture doc.

**Open Now filter**: check `vendor_operating_hours` for today's row against current time. **Handle overnight hours** — a vendor with `closes_at < opens_at` (e.g. opens 6PM, closes 2AM) is open right now if either (a) today's row and current time is between `opens_at` and midnight, or (b) yesterday's row and current time is between midnight and its `closes_at`. A plain `BETWEEN opens_at AND closes_at` breaks for exactly this case — test it explicitly with a late-night vendor, not just a normal 9-to-9 one.

---

## Stage 2 — the 10-seller rule

Three pools, concatenated, deduped, capped at 10:

**Pool 1 — Favorites** (max 3): join `favorites` for this user, order by distance.

**Pool 2 — Sponsored** (max 3): from `advertisements` where active + targeting this search context, ranked by:
```
visibility_score = (bid_amount * 0.4) + (proximity_score * 0.35) + (rating_normalized * 0.25)
```
This pool will be **empty until ads exist** (Phase 7) — build the slot/query now so it's a no-op, not a rewrite later. Every result in this pool must carry `isSponsored: true` and a label — never let a sponsored result render unlabeled.

**Pool 3 — Organic** (fills remaining slots up to 10): rank by
```
relevance_score = (0.5 * rating_normalized) + (0.3 * proximity_score) + (0.2 * completion_rate_or_recency)
```
where:
- `rating_normalized = rating_average / 5`
- `proximity_score = 1 - (distance_meters / radius_meters)`
- `completion_rate_or_recency` — use `completed_orders_count` normalized against the highest count in the result set as a placeholder if you don't have a better recency signal yet; refine once you have real usage data. Don't overthink this term.

**Dedupe**: a vendor in Pool 1 (favorites) should never also appear in Pool 2/3 in the same response. Backfill from Pool 3 if Pools 1/2 come up short — you always want to return up to 10, not stop early just because favorites/sponsored are thin.

**Search-text matching** (for `GET /v1/discovery?query=...`, distinct from plain browse): exact name/product match → label `Exact Match`. Otherwise rank by the same organic formula and label the top result `Top Rated Seller`, others `Nearby` or `Bestseller` depending on which score term dominates for that result. Keep this labeling simple — it's cosmetic, not a separate ranking system.

---

## Home feed (separate from the 10-seller endpoint, but reuses these pieces)

- **Top Sellers Nearby**: same organic formula as Pool 3 above, wider default radius (~2km vs search's tighter radius) since it's browse, not intent-driven.
- **Top Products Nearby**: different weighting — `(discount_pct * 0.3) + (proximity_score * 0.4) + (rating_normalized * 0.3)`. Discount-forward because that's what drives feed engagement.
- **Shop by Brands**: skip for MVP — admin-curated static list later, not an algorithm.

---

## AI Visual Search (Screen 05 — camera → nearby shops)

This is the **one piece in this doc that isn't from-scratch** — everything above (eligibility, ranking, pooling) is plain SQL because it's structured filtering over numeric fields at small scale. Visual search is a genuine vision-classification task; write your own image-recognition model and you're solving a completely different, much harder problem for no benefit. Use an external vision API here specifically.

### Flow

1. **Client uploads the photo.** Reuse the existing media-upload pattern (`POST /v1/media/upload-intents` → signed URL → client uploads directly to object storage) rather than sending raw image bytes through this endpoint — keeps this consistent with how every other image upload in the app already works, and keeps large binary payloads off your API process.
2. **`POST /v1/visual-search/identify`** with the uploaded asset's ID (not the raw file):
   ```
   POST /v1/visual-search/identify
   Authorization: Bearer <customer token>
   { imageAssetId, lat, lng, radiusMeters? }
   ```
   `imageAssetId` is a UUID from the media-upload intent. `radiusMeters` is optional (50–50000, default 5000).
3. **Call the vision API** (Google Cloud Vision label detection, or an equivalent generic image-labeling endpoint — any of them work, don't overthink the provider choice for MVP) with the stored image. It returns a ranked list of generic labels — e.g. a shampoo bottle photo comes back as `["bottle", "shampoo", "cosmetics", "plastic"]`, not an exact product name. This is normal; the API is not going to hand you "Head & Shoulders 340ml" directly.

   Identification is a no-op until both `VISUAL_SEARCH_API_URL` and `VISUAL_SEARCH_API_KEY` are set. If either is missing, the backend still returns HTTP 200 with `matches: []`, `providerAvailable: false`, and a message telling the operator to set those env vars (it does not throw).
4. **Match labels against your catalog**, not the raw vision-API output. Take the top 2–3 returned labels, run each through the same fuzzy text-match you'd use for regular search (`ILIKE`/`pg_trgm` against `master_products.name` and `products.name`), stop at the first label that produces real catalog hits. This is the actual "search" step — the vision API's job ends at "what is this," your existing search logic's job is "who nearby sells something matching that."
5. **Scope to nearby vendors with that item in stock**: run the matched product name through the same discovery eligibility filter (§Stage 1 above) plus `is_available = true` on the matching product, sorted by distance. This reuses your existing discovery query, just seeded with the vision API's label instead of a typed query string — don't build a separate ranking path for this.
6. **Log the attempt** — insert an `ai_processing_jobs` row (`operation: VISUAL_SEARCH`, `status`, `external_job_id` if the provider gives you one) per the DB doc's AI-data section, even though this is a synchronous call for MVP (vision-label APIs are typically sub-second, no need for the async job-polling pattern — just log it for cost tracking/debugging, don't build a polling UI around it).

### Response

```
POST /v1/visual-search/identify
  → {
      matches: [{ productId, vendorId, name, confidence, imageUrl? }],
      providerAvailable: true | false,
      message: string
    }
```

When the vision provider is configured, `providerAvailable` is `true` and `matches` are nearby in-stock catalogue hits (capped at 12). When env vars are unset, `providerAvailable` is `false` and `matches` is empty. When labels are found but nothing nearby is in stock, `matches` is empty with a no-nearby-match message.

### Fallback — no match found

If none of the top labels produce a nearby catalog hit (common early on, since your catalog is thin at launch): return `matches: []` with `providerAvailable: true` and a message. Don't return a hard error — "we identified something, but nobody nearby has it listed yet" is a real and expected outcome, not a failure state.

### What not to build here
- No custom-trained/fine-tuned model — a generic pre-built label-detection API is enough, this is explicitly the one place an external API is the right call rather than from-scratch.
- No async job-queue/polling UI for this — keep it a synchronous request/response for MVP; only revisit if the vision API you pick turns out to be slow enough to need it.
- No attempt to extract exact product/brand/pack-size from the image (OCR on packaging, logo detection) — generic label matching against your existing catalog text-search is enough for launch.

---

```
GET /v1/discovery?lat=&lng=&radiusMeters=&category=&openNow=&lateNight=&minRating=&query=
  → {
      sponsored: [{ ...vendor, isSponsored: true }],
      topRated: [...],
      all: [...],
      // or for the search-with-query variant:
      results: [{ ...vendor/product, matchLabel: "Exact Match"|"Top Rated Seller"|"Nearby"|"Bestseller" }]
    }
```

---

## Test explicitly before calling this done

- A 5★ vendor 400m away vs a 3★ vendor 100m away — confirm the actual output matches what the weights *should* produce, don't assume the code is right just because it compiles.
- Late-night vendor (overnight hours) shows correctly under "Open Now" at 1 AM, correctly excluded at 3 PM.
- Sponsored pool empty (pre-ads) → organic pool correctly fills all 10 slots, no crash on empty array.
- A favorited vendor never double-appears in the organic pool.
- Radius edge: a vendor exactly at the boundary distance — decide inclusive vs exclusive and be consistent.
- Visual search: a photo with no nearby catalog match returns the identified label + empty shop list, not an error.
- Visual search: confirm the vision-API call failing/timing out doesn't crash the endpoint — degrade to "couldn't identify, try text search" instead.

## Don't build yet
- PostGIS.
- Automated bid-conflict resolution for sponsored slots (Phase 3 ad rollout) — fixed pricing + this formula is enough until real ad volume exists.
- Personalized ranking beyond rating/proximity/favorites (no ML, no purchase-history weighting) — not needed for MVP.
