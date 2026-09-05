# Nazdikwala — Home Feed, Explore Feed, Banners & Ads Placement

## TL;DR for Arpit

- **Search bar** (on Home and on Explore) — unchanged, works exactly as in the search-algorithm doc: eligibility filter → 10-seller pooling (favorites/sponsored/organic) → ranked results.
- **Explore** = that same search bar, with an infinite-scroll **mixed feed** rendered below it (shops + products + sponsored + banners interleaved). This feed is a separate endpoint (`GET /v1/feed`) from search — different pagination style (cursor, not capped-10), different ad-density rule (ratio, not a hard max-3).
- **Categories tab** — no algorithm needed. List categories → tap one → filtered vendor list using the same eligibility filter + organic ranking as everything else, just scoped to `categoryId`.
- **Filter chips on Explore** (`All/Shops/Products/Food/Services`) are a content-type filter on the feed endpoint, not a new categories list — don't confuse with the platform `categories` table.
- **Banners**: vendor-paid only (`advertisements`, same ad-wallet mechanism as sponsored search) — no separate platform-banner system, that was my error in an earlier draft, removed.
- **Ads**: one `visibility_score` formula (`bid*0.4 + proximity*0.35 + rating*0.25`), reused for every placement type (search, category boost, feed banner) so ranking logic never forks into multiple systems.
- **Build order**: categories endpoint first (trivial) → feed with organic-only ranking (ship before any ads exist) → wire in sponsored/banner injection once ad campaigns exist on the other side — should be additive, not a rewrite, if the no-op-when-empty check is built correctly from the start.

---

Extends the search-algorithm doc. Covers: category browse setup, banners, the mixed Explore feed (this is the new piece — shops/products/sponsored interleaved in one infinite scroll), and the finalized ad-ranking formula applied consistently across every placement type.

**Ownership split**: the feed/ranking logic here is Discovery domain (Arpit's) — same as the search doc. The *ad campaign creation, Ad Wallet debit (`wallets` with `wallet_type=AD`), and admin banner CRUD* stays in Orders/Payments-adjacent domain. Discovery endpoints only **read** active ads/banners and decide where they get placed in a feed.

---

## 1. Categories

**Categories tab**: trivial, no algorithm — list all categories, tap one → filtered vendor list. Reuses the existing discovery eligibility filter (§Stage 1 in the search doc) with `category_id` pinned, sorted by the same organic formula. No sponsored injection, no special ranking — just a scoped version of discovery.

```
GET /v1/categories                        → flat list
GET /v1/discovery?categoryId=&lat=&lng=   → vendors in that category, organic-ranked, no pooling/sponsored logic needed
```

Don't build anything more elaborate than this for the Categories tab.

**Explore search bar**: works exactly like the existing search endpoint from the search doc (`GET /v1/discovery?query=...`) — unchanged. Explore = that same search bar with the mixed feed (§3 below) rendered underneath it, not a new search mechanism.

---

## 2. Banners

Vendor-funded only — same `ads` / Ad Wallet (`wallets.wallet_type=AD`) mechanism as sponsored search, nothing new to build here beyond what the ads system already covers.

**Banner slot in a feed response**: `{ type: "banner", vendorId, ...display fields, isSponsored: true }`. Which banner fills a slot is decided the same way as any sponsored placement — rank active `HOMEPAGE_BANNER` ads by the `visibility_score` formula (§4), rotate among them so the same one doesn't show every time.

If you later want a non-vendor, platform-funded promotional banner (a generic acquisition push not tied to any shop), that's a separate small addition when you actually decide to build it — not something to design speculatively now.

---

## 3. The Explore feed — mixed shops/products/sponsored algorithm

This is different from the capped 10-seller discovery endpoint — it's an **infinite-scroll, cursor-paginated** feed, so the "max 3 sponsored total" rule from search doesn't apply here (a long scroll session would only ever see 3 sponsored items and then never again, which defeats the point of a paid placement). Use a **density ratio** instead.

### Item pool

Pull two ranked candidate lists using the formulas already established in the search doc:
- Organic **vendor** candidates — `relevance_score` formula (rating/proximity/completion-rate weighted).
- Organic **product** candidates — the Top-Products-Nearby formula (discount/proximity/rating weighted).
- **Sponsored** candidates — any active `advertisements` targeting search/feed placement, ranked by the ad `visibility_score` (§4 below).
- **Banner** candidates — from §2, one slot roughly every screen-height of scroll, not every item.

Both organic formulas already output roughly comparable 0–1 normalized scores, which is what lets you interleave vendor cards and product cards fairly in one feed without a separate cross-type calibration step — don't build additional normalization logic here, the existing formulas are already scaled for this.

### Interleaving rule

1. Merge organic vendor + organic product candidates into one list, sorted descending by their respective normalized scores (comparing across types directly, since both are 0–1).
2. Walk that merged list and inject:
   - **One sponsored card every 6 organic items** (≈15% ad density — reasonable feed load, doesn't overwhelm), never two sponsored items adjacent.
   - **One banner slot every ~10 items** (roughly one per screen-height on scroll), pulled from active `HOMEPAGE_BANNER` ads only.
3. Every sponsored item — card or banner — carries `isSponsored: true` and renders with the "Sponsored" tag, no exceptions, matching the PRD's UX rule that ads must never appear unlabeled.
4. If the sponsored/banner pools are empty (pre-ads, which will be true for a while after launch), just skip those injection points — don't leave gaps, the organic feed continues normally. Build this as a no-op-when-empty check now so nothing needs rewriting once ads exist.

### Pagination

Cursor-based, not offset-based — infinite scroll needs stable ordering as new content gets added between page loads:
```
GET /v1/feed?lat=&lng=&type=all|shops|products|food|services&cursor=
  → { items: [...], nextCursor }
```
Cursor should encode `(score, id)` so ties break deterministically — don't cursor on score alone, two items can tie.

### Type filter interaction with sponsored/banner injection

When a filter chip is active (e.g. `type=shops`), only inject sponsored items that match that type — a sponsored *product* card shouldn't appear when the user has filtered to "Shops" only. Banners can still appear across any filter unless the banner's own targeting says otherwise (most platform banners are generic and filter-agnostic; vendor banners you may want to scope to their own category later, not required for MVP).

---

## 4. Ads algorithm — finalized, applied consistently

One formula, reused everywhere an ad can appear, so there's no divergence between "how search ranks sponsored slots" and "how the feed ranks sponsored slots":

```
visibility_score = (bid_amount_normalized * 0.4) + (proximity_score * 0.35) + (rating_normalized * 0.25)
```

Where it applies, per `ad_product.type`:

| Ad type | Where it shows | Placement rule |
|---|---|---|
| `SPONSORED_SEARCH` | Top of search results / discovery's Pool 2 | Max 3, per the 10-seller rule (search doc §Stage 2) |
| `CATEGORY_BOOST` | Top of a category-filtered browse (e.g. Explore with `type=shops` + a category selected, or the dedicated category page) | Max 3, same formula, scoped to vendors in that category only |
| `HOMEPAGE_BANNER` | Explore feed banner slots (§2/§3) | Rotated by recency/bid among active banner ads, ~1 slot per 10 feed items |
| `JOB_BOOST` | Top of jobs feed | Separate from this doc — jobs feed isn't part of the mixed Explore feed, keep its own simple pinned-listing logic |

Conflict resolution when multiple vendors bid for the same limited slot (e.g. 5 vendors want one of 3 sponsored search slots): rank by `visibility_score`, take the top N. **Don't build automated real-time bidding for MVP** — fixed pricing per the ad-products table, first-come-plus-score-tiebreak is enough until you have real simultaneous-bidder volume, per the earlier ads-system decision. This formula is what decides *ranking among already-purchased active ads*, not an auction mechanism.

**Ad event logging** applies identically regardless of which placement type showed the ad — one `ad_events` write (`IMPRESSION` on render, `CLICK` on tap) per surfaced ad, tagged with which placement type it appeared in (`context: "search" | "feed" | "category" | "banner"`) so the vendor's ROI dashboard can eventually break this down, even if you don't build that breakdown UI for MVP.

---

## 5. Build order

1. Categories endpoint (§1) — trivial, do it early, unblocks the Categories tab.
2. Home feed rails (already in the backend plan) + banner table + platform-banner admin seed data (§2).
3. Explore feed endpoint with organic-only interleaving first (§3) — ship this before any ads exist, sponsored/banner injection points as documented no-ops.
4. Wire in sponsored/banner injection (§3/§4) once ad campaigns exist on the Orders/Payments side — this is additive to the feed endpoint, not a rewrite, if you built the no-op skip correctly in step 3.
