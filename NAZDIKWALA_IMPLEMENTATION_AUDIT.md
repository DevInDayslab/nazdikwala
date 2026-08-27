# Nazdikwala Implementation Audit

Audited against `docs/PRD.md` (source of truth). Inspected live code in `backend/`, `apps/customer-app/`, `apps/vendor-app/`, `apps/vendor-web/`, `apps/admin-panel/`, and `backend/drizzle/`. **No application code was modified.**

`docs/API.md` and `docs/ARCHITECTURE.md` are stale: they still claim only `GET /health` exists. The Fastify API already registers a large `/v1` surface in `backend/src/routes/v1.routes.ts`. This audit uses **code**, not those docs.

---

## Dashboard

```
TOTAL PRD FEATURES: 108

🟢 COMPLETE:          3
🟡 PARTIAL:          51
⚠️ BROKEN:            4
🔵 FRONTEND ONLY:    12
🟣 BACKEND ONLY:      4
🔴 NOT IMPLEMENTED:  34

OVERALL COMPLETION:  29%
MVP COMPLETION:      38%   (Phase 1 only)

CUSTOMER APP:        41%
VENDOR APP:          47%
BACKEND:             42%
DATABASE:            36%
PAYMENTS:            28%
DELIVERY:            18%
NOTIFICATIONS:       12%
MONETIZATION:         9%
```

Completion method: `COMPLETE=100`, `PARTIAL=50`, `BROKEN=20`, `FRONTEND ONLY=15`, `BACKEND ONLY=20`, `NOT IMPLEMENTED=0`, averaged equally across the 108 PRD-mapped features below. UI screens and unused tables do not count as complete.

**Brutal summary:** the product has a real Fastify + PostgreSQL core for **discovery, single-vendor cart, vendor catalogue, and Direct UPI dual-confirmation**. It does **not** have WhatsApp Business routing (Phase 1 exit criterion), Razorpay, ledgers, ads, delivery partners, admin, or object storage. Large parts of both Flutter apps still fall back to mock catalogues, fake orders, and snackbar-only actions.

---

## Overall Progress

| Metric | Count |
| --- | ---: |
| Total PRD features | 108 |
| Complete | 3 |
| Partial | 51 |
| Broken | 4 |
| Frontend only | 12 |
| Backend only | 4 |
| Not implemented | 34 |
| Overall completion | **29%** |
| Phase 1 (MVP) completion | **38%** |

---

## Feature Status Table

| ID | Module | Feature | PRD Requirement | Frontend | Backend | Database | Integration | Status | Completion % | Evidence | Missing Work |
| -- | ------ | ------- | --------------- | -------- | ------- | -------- | ----------- | ------ | -----------: | -------- | ------------ |
| C01 | Core/User | Authentication / onboarding | MSG91/OTP login, session, profile bootstrap | MSG91 widget + onboarding screens | `POST /v1/auth/login`, refresh, logout, `GET /v1/me` | `users`, `auth_sessions` | MSG91 widget if configured | 🟡 PARTIAL | 50 | `apps/customer-app/lib/features/auth/data/auth_repository_impl.dart`; `backend/src/services/auth.service.ts`; `backend/src/db/schema/identity.ts` | Production OTP is client-only. `POST /v1/auth/otp/request` and `/verify` throw. Customer still calls them. Vendor prod login is MSG91; vendor OTP is **dev-only**. |
| C02 | Core/User | Location / GPS | Permissioned GPS for micro-radius discovery | GPS + onboarding location + picker | Discovery consumes `lat`/`lng` | Vendor lat/lng; address lat/lng as varchar | Device GPS | 🟡 PARTIAL | 50 | `apps/customer-app/lib/core/location/location_provider.dart`; `backend/src/utils/geo.ts` | Falls back to hardcoded Bhopal. Non-prod `POST /v1/dev/relocate-vendors` moves seed shops to the device. No persisted live customer location. |
| C03 | Core/User | Hyperlocal discovery | Nearby verified supply, ranking | Home + shops call `/v1/discovery` | Bounding box + Haversine | `vendors` + lat/lng index | None (no PostGIS) | 🟡 PARTIAL | 55 | `backend/src/services/discovery.service.ts`; `apps/customer-app/lib/features/discovery/data/discovery_repository_impl.dart` | Non-prod expands empty radius to nearest seeds. Ranking is favorite → sponsored boolean → distance. No bid. |
| C04 | Core/User | 50 m / nearby discovery | Configurable radii starting at 50 m | Home default 5 km; shops can use 1 km | `radiusMeters` min 50 max 50000, default 5000 | Lat/lng numeric | None | 🟡 PARTIAL | 40 | `backend/src/validators/index.ts` (`min(50)`); `apps/customer-app/lib/features/discovery/application/discovery_provider.dart` (`homeDiscoveryParams` default 5000) | 50 m is allowed, not the default product experience. No 100 m / 500 m filter chips wired to API. |
| C05 | Core/User | Search | Text, category, ID lookup, QR | Search screen + home overlay | `/v1/discovery?query=` and unused `/v1/search` | Product/vendor ILIKE | None | 🟡 PARTIAL | 45 | `discovery_repository_impl.dart` `search()`; `apps/customer-app/lib/features/search/presentation/search_screen.dart`; `search_mock_data.dart` | Explore grid and recents still use `SearchMockData`. `/v1/search` is unused by Flutter. |
| C06 | Core/User | 10-seller rule | ≤3 favourites, ≤3 labelled ads, ≤3 organic; rest Premium | Home `limit: 10` | Returns up to `limit`; separate `sponsored` slice of 3 | `is_sponsored`, `favorites` | None | 🟡 PARTIAL | 35 | `discovery.service.ts` `rankVendors` + `sponsored.slice(0, 3)`; `homeDiscoveryParams` | Server does **not** assemble 3+3+3. Sponsored are also mixed into `vendors`. No Premium expansion. |
| C07 | Core/User | Favorites | Save shops; use in 10-seller mix | Profile + shops filter + API sync | GET/POST/DELETE `/v1/me/favorites/:vendorId` | `favorites` unique (user, vendor) | None | 🟢 COMPLETE | 100 | `profile_repository_impl.dart`; `v1.routes.ts`; `vendors.ts` `favorites` | Discovery ranks favorites first but does not cap at 3. |
| C08 | Core/User | Filters | Distance, Open Now, Late Night, category, price, rating | Some chips (nearby / top rated / favorites / deals) | `openNow`, `lateNight`, `minRating`, `category`, `sortBy` | Operating hours + flags | None | 🟡 PARTIAL | 45 | `discoveryQuerySchema`; `shops_near_you_screen.dart` | No price filter. Distance chips are incomplete. Deals filter is local/mock. |
| C09 | Core/User | Categories | Shops, Food, Services, Jobs, Events; extensible | Categories screen + home row | `GET /v1/categories` | `categories` | Seeded platform categories | 🟡 PARTIAL | 50 | `platform-categories.ts`; `categories_screen.dart`; `categories_mock_data.dart` | Events marked coming soon. UI still mixes mock tiles. |
| C10 | Core/User | Vendor profiles | Public profile: verification, orders, status, rating, ID, QR | Shop detail from API with mock fallback | `GET /v1/vendors/:id`, `/storefront` | `vendors` | None | 🟡 PARTIAL | 55 | `catalog.service.ts`; `shop_detail_screen.dart` | On API error, mock shop is shown. Report actions are fake. |
| C11 | Core/User | Product catalog | Visible catalogue with price/availability | Storefront + catalogue + product detail | `/storefront`, `/catalogue`, `/products/:id` | `products`, `catalog_sections`, `inventory` | None | 🟡 PARTIAL | 60 | `catalog_repository_impl.dart`; `backend/src/services/catalog.service.ts` | Product UI still imports mock data for rails/similar items. |
| C12 | Core/User | Cart | Single-vendor cart, server totals | Cart + checkout | `GET/PUT /v1/cart` | `carts`, `cart_items` | None | 🟡 PARTIAL | 55 | `cart_repository_impl.dart`; `profile.service.ts` `replaceCart`; `cart_provider.dart` | Offline/mock path seeds dummy items. Coupon toggle is local. Backend enforces one vendor. |
| C13 | Core/User | Universal cart | Split multi-vendor checkout (PRD: not unless future) | UI `sellerGroups` | Rejects mixed vendors | Single `carts.vendorId` | None | 🔴 NOT IMPLEMENTED | 0 | `cart_models.dart` `sellerGroups`; `createOrder` uses one `vendorId` | PRD currently forbids this. Mock cart can show multiple sellers; API cannot checkout them. |
| C14 | Core/User | Price history | Attributable, timestamped history | Model parsed; Premium copy only | Written on product create/update; returned on product GET | `product_price_history` | None | 🟣 BACKEND ONLY | 20 | `catalog.repository.ts` insert; `catalog.service.ts`; `profile_screens.dart` Premium marketing | No product-detail chart. Gated as Premium in UI with no backend entitlement check. |
| C15 | Core/User | WhatsApp contact | Deep-link questions to WhatsApp, no internal chat | `wa.me` on vendor order screens; **in-app SSE chat** | WhatsApp env unused; full messaging API | `conversations`, `messages` | None | 🟡 PARTIAL | 40 | `vendor-app/.../new_order_request_screen.dart`; `backend/src/services/messaging.service.ts` | PRD non-goal is internal chat — that **is** what shipped. WhatsApp Business templates are missing. |
| C16 | Core/User | Reviews / ratings | Post-completion rating from app or WhatsApp | Rate-order UI | `POST /v1/orders/:id/reviews` | `reviews` unique per order | None | 🟡 PARTIAL | 35 | `order.service.ts` `createReview`; `orders_provider.dart` `submitReview` | Customer submit is **local memory only** — does not call API. Vendor `ratingAverage` never recomputed. No WhatsApp review flow. |
| C17 | Core/User | Report seller | Reasons including `fraud`, `fake_listing` | Bottom sheets + snackbars | No `/reports` route | No `reports` table | None | 🔵 FRONTEND ONLY | 15 | `shop_detail_screen.dart` `_submitReport`; `rate_order_screen.dart` | Snackbar pretends success. No persistence, queue, or admin. |
| C18 | Core/User | Order placement | Create request with fulfillment + payment | Checkout → `POST /v1/orders` | Order create, idempotency, snapshots | `orders`, `order_items`, `idempotency_keys` | None | 🟡 PARTIAL | 55 | `checkout_order_repository.dart`; `order.service.ts` `createOrder` | Customer payment method enum is **Direct UPI only**. Taxes/platform fee hardcoded 0. Coupon code not sent from checkout. |
| C19 | Core/User | Order tracking | Lifecycle UI + live status | Order detail from API; track screen uses in-memory list | Status history on GET order | `order_status_history` | None | ⚠️ BROKEN | 20 | `orders_repository_impl.dart`; `orders_screen.dart` `orElse: OrdersMockData.pastOrders`; `orders_provider.dart` `_startDeliverySimulation` | Past-order list shows **fake orders** if API is loading/error. Track screen does not poll `GET /v1/orders/:id`. Mock mode simulates delivery on a timer. |
| V01 | Vendor | Vendor onboarding | Create storefront, hours, fulfillment, UPI | Multi-step Flutter onboarding | `POST /v1/vendors` | `vendors`, payment profile, hours | None | 🟡 PARTIAL | 60 | `vendor_onboarding_provider.dart`; `vendor.service.ts` `createVendor` | Non-prod auto-`VERIFIED`. Production stays `PENDING` with no admin approval API. |
| V02 | Vendor | Profile | Identity, contact, address, hours, bank/UPI, fulfillment | Store + payment screens | PATCH `/vendors/me`, payment-profile, hours | `vendors`, `vendor_payment_profiles` | None | 🟡 PARTIAL | 60 | `vendor_repository_impl.dart`; `vendor.service.ts` | Local cache fallback on API failure can serve stale profile. |
| V03 | Vendor | Verification | Admin approve/reject with audit | Hardcoded “VERIFIED VENDOR” copy | Status enum; auto-verify script in non-prod | `vendor_verification_status` | No admin | 🟡 PARTIAL | 30 | `verify-pending-vendors.ts`; `vendor.service.ts` create path | No `POST /v1/admin/vendors/:id/verification`. Production vendors are invisible until manually verified. |
| V04 | Vendor | Trust badges | Public verification, order count, rating | Static badge UI | Fields exist (`completedOrdersCount`, rating) | Columns on `vendors` | None | 🔵 FRONTEND ONLY | 15 | `store_screen.dart` `'VERIFIED VENDOR'` | Counts/ratings are seed or static. Reviews do not update them. |
| V05 | Vendor | Storefront | Digital storefront for customers | Customer storefront + vendor preview | `/storefront` | vendors + sections + products | None | 🟡 PARTIAL | 55 | `catalog.service.ts` `getStorefront` | Banner/media is URL/local disk, not object storage. |
| V06 | Vendor | Product management | Quick add / master / Billing Baba | Catalog manager + add/edit | CRUD `/vendors/me/products` | `products` | None | 🟡 PARTIAL | 55 | `vendor-catalog.service.ts`; `catalog_repository_impl.dart` | No master catalogue attach. No menu OCR. Image is a URL string. |
| V07 | Vendor | Inventory | Qty + availability | Per-item inventory API calls | PATCH availability + inventory | `inventory` | None | 🟡 PARTIAL | 50 | `vendor-catalog.service.ts` `updateInventory` | No bulk. Restock requests ignored on restock. |
| V08 | Vendor | Out-of-stock | Toggle OOS | Availability switch | `isAvailable` on product + inventory | boolean flags | None | 🟡 PARTIAL | 55 | `PATCH .../availability` | Customer restock CTA not wired. |
| V09 | Vendor | Bulk updates | Bulk category availability | No implementation found after repository inspection. | No bulk endpoint | N/A | None | 🔴 NOT IMPLEMENTED | 0 | Searched `bulk` in `backend/src` and vendor-app | Need category-level availability PATCH. |
| V10 | Vendor | Open / Closed / Busy | Immediate discovery + acceptance effect | Online toggle OPEN/CLOSED only | PATCH status accepts OPEN/CLOSED/BUSY | `vendor_operational_status` | None | 🟡 PARTIAL | 45 | `v1.routes.ts` `/vendors/me/status`; `vendor_profile_provider.dart` `setOnline` | **BUSY not in vendor UI.** CLOSED vendors still appear unless `openNow` filter used. |
| V11 | Vendor | Late-night status | Separate late-night opt-in | Happy-hour screen toggle | `PATCH /vendors/me` `isLateNight` | `vendors.is_late_night` + index | None | 🟡 PARTIAL | 50 | `vendor_profile_provider.dart` `setLateNightClearance`; `offers_happy_hour_screen.dart` | Customer late-night filter exists; home does not default to it. |
| V12 | Vendor | Nazdikwala ID | Unique public ID | Shown on QR screen | Generated `NW-VN-####`; `GET /vendors/by-code/:id` | `unique_nazdikwala_id` unique | None | 🟡 PARTIAL | 55 | `vendor.service.ts` `generateNazdikwalaId`; `v1.routes.ts` | Random 4-digit suffix can collide (retry not shown). |
| V13 | Vendor | QR generation | Printable QR of Nazdikwala code | Client `qr_flutter` from shop id | Lookup by code/UUID | ID column only | None | 🟡 PARTIAL | 40 | `shop_qr.dart` comment “until shop profile / QR APIs are wired”; `shop_qr_parser.dart` | Payload is local, not a signed server asset. PDF download is client-side. |
| V14 | Vendor | Order management | Accept/reject/status in app + WhatsApp | Vendor orders + rider + UPI claim | accept/reject/status/rider | orders + history | None | 🟡 PARTIAL | 60 | `orders_repository_impl.dart` (vendor); `order.service.ts` | No WhatsApp interactive buttons. No push. |
| V15 | Vendor | Billing Baba sync | Controlled POS sync | Connect button on catalog setup | No sync route | No `vendor_integrations` | None | 🔵 FRONTEND ONLY | 15 | `catalog_setup_screen.dart` `billing_baba_connect` | Button is local UI state. |
| V16 | Vendor | WhatsApp order handling | Interactive ACCEPT/REJECT templates | `wa.me` deep link only | Env vars only; no webhook | No `whatsapp_events` | Missing | 🔴 NOT IMPLEMENTED | 0 | `backend/src/config/index.ts` `whatsapp:`; no `/v1/webhooks/whatsapp` | Phase 1 exit criterion is unmet. |
| D01 | Delivery | Self pickup | Customer collects | Checkout fulfillment | `SELF_PICKUP` on create | `fulfillment_type` enum | None | 🟡 PARTIAL | 55 | `order.service.ts`; `checkout_screen.dart` | Skip `OUT_FOR_DELIVERY` allowed in state machine helper; vendor UI may still show delivery steps. |
| D02 | Delivery | Vendor delivery | Vendor staff dispatch | Checkout + rider name/phone | `VENDOR_DELIVERY` + `assignRider` | `rider_name`, `rider_phone` on orders | None | 🟡 PARTIAL | 50 | `PATCH /vendors/me/orders/:id/rider` | No rider auth, location, or COD float. |
| D03 | Delivery | Platform delivery | Assign partner / fleet | Checkout option `PARTNER_DELIVERY` | Flat fee 4900 paise | Same order row | None | 🟡 PARTIAL | 25 | `PARTNER_DELIVERY_FEE_MINOR = 4900` | No assignment API, no partner app, fee is a magic number. |
| D04 | Delivery | Delivery partner | Partner surface, earnings | No implementation found after repository inspection. | Role enum `DELIVERY_PARTNER` unused | No `delivery_partners` | None | 🔴 NOT IMPLEMENTED | 0 | `enums.ts` `userRoleEnum` | Entire partner domain missing. |
| D05 | Delivery | Order assignment | Admin/dispatcher assign | None | No `/delivery-assignment` | No `deliveries` | None | 🔴 NOT IMPLEMENTED | 0 | Planned in `docs/API.md` only | Need deliveries table + assign endpoint. |
| D06 | Delivery | Tracking | Consistent lifecycle to customer | Track screen + order detail timeline | Status timestamps | `order_status_history` | None | 🟡 PARTIAL | 35 | `order_track_screen.dart`; mock `trackingImageUrl` | No live GPS. Map is a static image in mock data. |
| D07 | Delivery | Delivery states | Dedicated delivery state machine | Mapped from order status | Order statuses only | No `delivery_status_history` | None | 🟡 PARTIAL | 30 | `order-state-machine.ts` | Fulfillment is flattened onto `orders`. |
| D08 | Delivery | Delivery wallet | Partner earnings wallet | None | None | No wallets | None | 🔴 NOT IMPLEMENTED | 0 | No `wallets` / `wallet_transactions` in drizzle | Blocked on financial schema. |
| D09 | Delivery | COD / rider float | Track cash-in-hand; suspend over threshold | None | COD payment mode exists; no float | No float columns | None | 🔴 NOT IMPLEMENTED | 0 | `orderPaymentModeEnum` includes `COD` | No collector identity, no threshold, no suspension. |
| P01 | Payments | Razorpay flow | Pay → accept → fulfill; webhook capture | No Razorpay SDK in customer checkout | `POST /v1/payments/razorpay/orders` **invents** `rzp_order_*` ids | `payments` | **Not calling Razorpay** | ⚠️ BROKEN | 20 | `PaymentService.createRazorpayOrder` in `order.service.ts` (`providerOrderId = rzp_order_...`, `keyId \|\| "rzp_test_placeholder"`) | No SDK, signature, capture, or refund. Unsafe to enable in production. |
| P02 | Payments | Direct UPI / QR | Accept first, then reveal UPI; dual confirm | Checkout UPI + screenshot upload | Instructions after CONFIRMED; confirmations | `payments.screenshot_asset_id` | UPI deep link | 🟡 PARTIAL | 70 | `checkout_order_repository.dart`; `getDirectUpiInstructions`; `backend/tests/direct-upi.test.ts` | Strongest payment path. Missing WhatsApp/FCM, background expiry, real QR image generation. |
| P03 | Payments | COD | Enabled vendors/workflows | Not in `CheckoutPaymentMethod` | `createOrder` supports `COD` | enum + vendor `payment_flow` | None | 🟣 BACKEND ONLY | 20 | `checkout_constants.dart` `enum CheckoutPaymentMethod { upi }`; `order.service.ts` | Customer cannot select COD. No cash tracking. |
| P04 | Payments | Payment states | Pending/captured/marked/confirmed/refunded/disputed | Mapped in order models | Enums + Direct UPI transitions | `order_payment_status` | None | 🟡 PARTIAL | 45 | `enums.ts`; `orders_api_models.dart` | `CAPTURED` never set (no Razorpay). `REFUNDED` never written. |
| P05 | Payments | Vendor payment confirmation | Distinct from customer “I paid” | Vendor claim screen + vendor-web panel | `POST /orders/:id/payment-confirmations` | payment + order status | None | 🟡 PARTIAL | 65 | vendor `orders_repository_impl.dart` `confirmPayment`; `PaymentClaimedPanel.tsx` | Vendor-web page is a stub around the panel. No WhatsApp prompt. |
| P06 | Payments | Refunds | Razorpay refund + ledger | Copy/help text only | Reject does **not** refund | No `refunds` table | None | 🔴 NOT IMPLEMENTED | 0 | `rejectOrder` only sets REJECTED | PRD: rejection of captured Razorpay must refund. Impossible today. |
| P07 | Payments | Disputes | P2P conflict → 15 min → cancel | Limited UI | Auto-escalate on read; deny payment | timestamps on orders | None | 🟡 PARTIAL | 40 | `escalateDirectUpiIfNeeded`; `DIRECT_UPI_DISPUTE_RESOLUTION_WINDOW_MS` | No `POST /disputes`, no evidence store, no admin resolve. Lazy, not scheduled. |
| P08 | Payments | 5-minute order expiry | Unanswered requests expire | Relies on next GET | `expiresAt` + `expireOrderIfNeeded` | `orders.expires_at` | No worker | 🟡 PARTIAL | 45 | `ACCEPTANCE_WINDOW_MS = 5 * 60 * 1000` | Expires only when someone reads the order. Funds not trapped for Direct UPI (pay after accept) but vendor SLA is not enforced live. |
| P09 | Payments | Razorpay webhook / verification | Raw-body signature + idempotent event | None | **No `/v1/webhooks/razorpay`** | No `payment_events` | Missing | 🔴 NOT IMPLEMENTED | 0 | Grep: webhook secret in env only | Cannot mark CAPTURED safely. |
| P10 | Payments | State-machine correctness | Payment-dependent fulfillment rules | Partial UI gating | `order-state-machine.ts` + service checks | enums | Tests for Direct UPI | 🟡 PARTIAL | 55 | `canStartFulfillment`; `backend/tests/orders.test.ts` | Razorpay/COD/refund/dispute admin paths incomplete. |
| F01 | Financial | Orders ledger | Immutable split entries | None | Totals on `orders` only | No `ledger_entries` | None | 🔴 NOT IMPLEMENTED | 0 | `docs/DATABASE.md` planned vs drizzle | Item/tax/fee/discount not ledgered. |
| F02 | Financial | Platform ledger | Platform fee, coupon subsidy | Fees hardcoded 0 | No ledger service | Missing | None | 🔴 NOT IMPLEMENTED | 0 | `platformFeeMinor = 0` in `createOrder` | |
| F03 | Financial | Vendor wallet | Settlement wallet (not ad wallet) | Mock ₹650 in profile when `useApi` false | None | Missing | None | 🔴 NOT IMPLEMENTED | 0 | `profile_provider.dart` mock wallet | |
| F04 | Financial | Delivery wallet | Partner earnings | None | None | Missing | None | 🔴 NOT IMPLEMENTED | 0 | | |
| F05 | Financial | Settlement | Daily/T+1/T+2 cycles | None | No `/admin/settlements/run` | No `settlements` | None | 🔴 NOT IMPLEMENTED | 0 | | |
| F06 | Financial | Payouts | Razorpay/X payouts | None | None | Missing | None | 🔴 NOT IMPLEMENTED | 0 | | |
| F07 | Financial | Transaction history | Customer/vendor history | Mock list in profile | None | Missing | None | 🔵 FRONTEND ONLY | 15 | `profile_mock_data.dart` `WalletTransaction` | API mode zeros the wallet. |
| O01 | Coupons | Vendor coupons | Vendor-funded codes | Happy-hour creates % coupon | POST/GET `/vendors/me/coupons`; applied on order if `couponCode` | `coupons`, `coupon_redemptions` | None | 🟡 PARTIAL | 50 | `dashboard_repository_impl.dart`; `CouponService` | Customer checkout does **not** send `couponCode`. Cart “Apply coupon” flips a local bool. |
| O02 | Coupons | Platform coupons | Admin-funded; Razorpay only | No admin create UI | Validate blocks Direct UPI | `funding_source` | None | 🟡 PARTIAL | 30 | `validateCouponInternal` PLATFORM + DIRECT_UPI | No admin API to create platform coupons. |
| O03 | Coupons | Item discounts | Vendor-funded item markdowns | MRP vs price shown | Line snapshot `mrp - price` | order_items.discount | None | 🟡 PARTIAL | 35 | `createOrder` line discount | No campaign entity; just catalogue price < MRP. |
| O04 | Coupons | Store-wide discounts | Store codes | Vendor coupon create | Vendor-scoped coupons | `coupons.vendor_id` | None | 🟡 PARTIAL | 45 | `vendor.service.ts` `createMyCoupon` | Not applied at customer checkout. |
| O05 | Coupons | Happy-hour discounts | Time-bound late-night offers | Offers screen | `isLateNight` + generic coupon | No offer schedule table | None | 🟡 PARTIAL | 30 | `offers_happy_hour_screen.dart` | No clock-window discount engine. |
| O06 | Coupons | Free delivery subsidies | Who pays delivery | Coupon type enum | `FREE_DELIVERY` returns `discountMinor = 0` in validate; **not applied** to delivery fee on create | enum exists | None | 🟡 PARTIAL | 20 | `CouponService` `FREE_DELIVERY` branch; `createOrder` ignores it | Who-bears-cost not modeled. |
| O07 | Coupons | Direct-UPI coupon restrictions | Platform coupons invalid on P2P | N/A (server) | Enforced | funding source | None | 🟢 COMPLETE | 100 | `order.service.ts` lines rejecting PLATFORM + DIRECT_UPI | Customer app never sends codes, so unused in practice. |
| O08 | Coupons | Checkout calculations | Server-authoritative totals | Displays local + order snapshot | Server subtotal/delivery/discount | numeric money | None | 🟡 PARTIAL | 50 | `createOrder` totals | Tax and platform fee always 0. Client coupon ignored. |
| A01 | Ads | Sponsored listings | Max 3 labelled; bid+proximity+rating | Sponsored chips + cards | `isSponsored` flag, cap 3 in `sponsored[]` | `vendors.is_sponsored` | None | 🟡 PARTIAL | 30 | `discovery.service.ts`; seed sets flags | Manual boolean, not a campaign. Home falls back to mock banners. |
| A02 | Ads | Category boosts | ₹399/week etc. | Mock “Category Dominator” card | None | None | None | 🔴 NOT IMPLEMENTED | 0 | `growth_ads.dart` preview | |
| A03 | Ads | Homepage banners | Paid local banners | `HomeSponsoredBanner` | No campaigns | None | None | 🔵 FRONTEND ONLY | 15 | `home_screen.dart` falls back to `HomeMockData.sponsoredBanners` | Shows fake ads when API sponsored list is empty. |
| A04 | Ads | Job boosts | ₹149 / 7 days | None | `jobs.is_boosted` column unused commercially | boolean | None | 🔴 NOT IMPLEMENTED | 0 | `catalog.ts` `jobs.isBoosted` | No purchase or ranking use beyond serialize. |
| A05 | Ads | Ad wallet | Prepaid, separate from settlement | Growth screen ₹500 mock | No wallet API | Missing | None | 🔵 FRONTEND ONLY | 15 | `growth_ads.dart` “until wallet / campaign APIs are wired” | |
| A06 | Ads | Ad recharge | Top-up | Top-up button UI | No `/vendor-wallet/top-ups` | Missing | None | 🔴 NOT IMPLEMENTED | 0 | | |
| A07 | Ads | Ad spending | Debit wallet on campaign | Mock spend labels | None | Missing | None | 🔴 NOT IMPLEMENTED | 0 | | |
| A08 | Ads | Bid + proximity + rating ranking | Blend; never override relevance | Labels only | Favorite/sponsored/distance sort | flag | None | 🔴 NOT IMPLEMENTED | 0 | `rankVendors` | |
| A09 | Ads | Sponsored labels | Always labelled | Chip “Sponsored” / “Ad” | `isSponsored` in JSON | flag | None | 🟡 PARTIAL | 40 | `vendor_ui_mapper.dart`; `search_result_card.dart` | Labels work when flag true; inventory is seeded/manual. |
| A10 | Ads | Impression tracking | People reached | Fake 2.4K metric | None | No `ad_events` | None | 🔴 NOT IMPLEMENTED | 0 | | |
| A11 | Ads | Click tracking | Menu opens | Fake 186 | None | Missing | None | 🔴 NOT IMPLEMENTED | 0 | | |
| A12 | Ads | WhatsApp / conversion tracking | WhatsApp leads | Fake 24 | None | Missing | None | 🔴 NOT IMPLEMENTED | 0 | | |
| A13 | Ads | Vendor growth dashboard | Plain-language metrics | Full mock screen | `GET /vendors/me/dashboard` is operational stats, not ads | N/A | None | 🔵 FRONTEND ONLY | 15 | `growth_ads_screen.dart`; `dashboard_repository_impl.dart` | Dashboard API is orders/catalog, not campaigns. |
| K01 | Catalog | Master product database | Canonical FMCG attach + local price | Catalog setup “master products” UI copy | No `master_products` | Missing | None | 🔴 NOT IMPLEMENTED | 0 | vendor catalog test mentions master products **UI** | |
| K02 | Catalog | Quick add | Photo, name, description, price | Add/edit item | `POST /vendors/me/products` | `products` | None | 🟡 PARTIAL | 60 | `vendor-catalog.service.ts` `createProduct` | Photo pipeline is URL / local upload, not moderated. |
| K03 | Catalog | Photo upload | Scoped object storage | Media upload service (vendor) | Upload intents + PUT content | `media_assets` | **Local disk** `.media-uploads` | 🟡 PARTIAL | 40 | `media.service.ts` `writeFile` under `process.cwd()/.media-uploads` | Object-storage env unused. Not Railway-safe. |
| K04 | Catalog | Menu upload | Menu photos → WhatsApp order request | No implementation found after repository inspection. | None | None | None | 🔴 NOT IMPLEMENTED | 0 | | |
| K05 | Catalog | Billing Baba synchronization | Inventory/price/stock sync | Connect toggle | No webhook / sync job | Missing | Missing | 🔵 FRONTEND ONLY | 15 | Same as V15 | |
| K06 | Catalog | Product pricing | Local price/MRP | Edit price | Validated MRP ≥ price; history row | numeric(12,2) | None | 🟡 PARTIAL | 60 | `vendor-catalog.service.ts` | No scheduled prices / happy-hour price. |
| K07 | Catalog | Inventory synchronization | POS → platform | None | None | `inventory` is manual | None | 🔴 NOT IMPLEMENTED | 0 | | |
| M01 | Communication | WhatsApp Business API | Operational templates | Deep links only | Env placeholders | Missing events table | Missing | 🔴 NOT IMPLEMENTED | 0 | `config/index.ts` `WHATSAPP_*` never read by a client | |
| M02 | Communication | Order notifications | Placed/confirmed/dispatched/delivered | OS permission onboarding only | Inserts `notifications` rows | `notifications` | No FCM/WA/SMS send | 🟡 PARTIAL | 25 | `order.service.ts` `repos.notification.create`; no Flutter `/v1/notifications` client | Inbox API unused. Channel delivery missing. |
| M03 | Communication | Vendor ACCEPT/REJECT webhook | Meta interactive, signed, idempotent | None | No `/v1/webhooks/whatsapp` | Missing | Missing | 🔴 NOT IMPLEMENTED | 0 | | |
| M04 | Communication | FCM | Engagement + reminders | Permission screen | FCM env unused | No `user_devices` | Missing | 🔴 NOT IMPLEMENTED | 0 | `notifications_screen.dart`; `config/index.ts` `fcm` | |
| M05 | Communication | SMS / OTP fallback | OTP or critical SMS | MSG91 widget | OTP table exists; request/verify throw for customers | `otp_challenges` unused in prod path | MSG91 | ⚠️ BROKEN | 20 | `auth.service.ts` `requestOtp`/`verifyOtp` throw; `auth_repository_impl.dart` still posts those URLs | Fallback path cannot issue tokens. |
| M06 | Communication | WhatsApp deep links | Contact vendor | `https://wa.me/$digits` | Stores `whatsappNumber` | column | url_launcher | 🟡 PARTIAL | 40 | vendor order screens | Not template-based; not consent/audit logged. |
| M07 | Communication | Review collection | App or approved WhatsApp flow | In-app form | API unused by app | `reviews` | None | 🔵 FRONTEND ONLY | 15 | `submitReview` does not HTTP | Combined with C16; this row is the WhatsApp/collection gap. |
| S01 | Specialized | Jobs | Geo, &lt;₹20k, apply / WhatsApp | List + apply | GET/POST jobs, apply | `jobs`, `job_applications` | None | 🟡 PARTIAL | 50 | `verticals.service.ts`; `jobs_provider.dart`; `jobs_repository.dart` | On API error Flutter **returns mock jobs**. No WhatsApp apply. Vendor list/create exists. |
| S02 | Specialized | Services | Discover + book slots | Urban services UI | `GET /v1/services`; vendor services catalogue | `services` | None | 🟡 PARTIAL | 35 | `urban_services_screen.dart`; `v1.routes.ts` GET `/services` | No `POST /service-bookings`. Slot UI is mock dates. |
| S03 | Specialized | Late-night discovery | Dedicated filter + boost | Query param available | `lateNight` filter | index | None | 🟡 PARTIAL | 45 | `discovery.service.ts`; `isLateNight` | No dedicated late-night home surface. |
| S04 | Specialized | Dining | Menu preview + taxes | Punjabi Dhaba / food screens | Shop catalogue for food vendors | products | None | 🟡 PARTIAL | 40 | `punjabi_dhaba_screen.dart`; `food_mock_data.dart` | Taxes/service charges not calculated. Mix of API + mock. |
| S05 | Specialized | Table booking | Reservations | Food widgets call API | `POST/GET /table-bookings`; vendor list | `table_bookings` | None | 🟡 PARTIAL | 45 | `table_booking_repository.dart`; `verticals.service.ts` | No confirm/cancel/no-show vendor UI. Status stays REQUESTED. |
| S06 | Specialized | Local events | Discovery / ticketing | “Fun & events coming soon” | None | None | None | 🔴 NOT IMPLEMENTED | 0 | `home_screen.dart` `_showComingSoon('Fun & events')` | |
| AI01 | AI | Visual search | Photo → nearby in-stock | Camera modal + fake shops | None | None | None | 🔵 FRONTEND ONLY | 15 | `visual_search_mock_data.dart` | Unsplash placeholders. |
| AI02 | AI | Vendor image enhancement | Assistive only | None | None | None | None | 🔴 NOT IMPLEMENTED | 0 | | |
| AI03 | AI | Demand capture / restock requests | Customer interest on OOS | No customer CTA found calling API | `POST /products/:id/restock-requests` raw insert | `restock_requests` | None | 🟣 BACKEND ONLY | 20 | `v1.routes.ts` insert; no unique (user, product) | No vendor demand dashboard. Duplicates allowed. |
| AI04 | AI | Automated restock notifications | Notify opted-in requesters | None | Inventory update does not scan requests | status varchar | None | 🔴 NOT IMPLEMENTED | 0 | `updateInventory` returns product only | |
| AI05 | AI | WhatsApp-first automation | Ops without heavy chat | Built opposite (SSE chat) | Messaging hub | conversations | SSE | 🔴 NOT IMPLEMENTED | 0 | PRD §1 / §8 vs `messaging.service.ts` | |
| X01 | Admin | Admin panel | Verify, moderate, disputes, campaigns, settlements | Placeholder page | No `/v1/admin/*` | No admin_users / audit_logs | None | 🔴 NOT IMPLEMENTED | 0 | `apps/admin-panel/src/app/page.tsx` | Blocks production verification. |
| X02 | Vendor web | Vendor dashboard | Desktop ops | Placeholder + payment-claims component | Reuses order APIs | N/A | None | 🟡 PARTIAL | 20 | `apps/vendor-web/src/app/page.tsx`; `PaymentClaimedPanel.tsx` | Not an operable dashboard. |
| X03 | Monetization | Customer Premium | Expanded results, cross-city, price history | Upgrade screen sets local flag | `users.is_premium` unused in discovery | column | None | 🔵 FRONTEND ONLY | 15 | `profile_screens.dart` `upgradeToPremium`; discovery ignores premium | |
| X04 | Platform | Object storage | Private media | Upload via API | Local filesystem | `media_assets.url` | Env unused | 🟡 PARTIAL | 25 | `media.service.ts`; `config` `objectStorage` | Will not survive Railway multi-instance. |
| X05 | Platform | Internal customer–vendor chat | **PRD non-goal** | Full Flutter chat | Full REST + SSE | conversations/messages | SSE hub | 🟡 PARTIAL | 50 | `messaging.test.ts`; both apps’ `messages_repository_impl.dart` | Implemented, tested, and **diverts** from WhatsApp-first. Counted partial vs PRD, not complete. |

---

# End-to-End Flow Status

## 1. Customer registration / login

`START → open app → MSG91 widget send OTP → MSG91 verify → POST /v1/auth/login → JWT + session → onboarding name/location → HOME`

| Step | Status |
| --- | --- |
| Welcome / phone UI | ✅ Working |
| MSG91 send/verify (if widget configured) | ⚠️ Partial — fails closed if `.env` missing (`otp_service.dart`) |
| `POST /v1/auth/login` + JWT | ✅ Working |
| `POST /v1/auth/otp/verify` fallback | ❌ Missing / throws (`auth.service.ts`) |
| Refresh / logout | ✅ Working |
| Name + GPS onboarding | ⚠️ Partial — location may stay Bhopal |

**First gap:** production-safe OTP fallback (`POST /v1/auth/otp/*` always 400).

## 2. Customer discovery

`START → GPS → GET /v1/discovery → map vendors → HOME / shops list → END`

| Step | Status |
| --- | --- |
| GPS | ⚠️ Partial |
| Discovery API + DB | ✅ Working |
| 50 m default experience | ❌ Missing (defaults 5 km) |
| 10-seller assembly | ⚠️ Partial |
| Mock contamination | ⚠️ Home banners / empty sponsored |

**First gap:** product still defaults to 5 km, not 50 m.

## 3. Search → vendor → product → cart

`START → query → discovery search → shop → catalogue → product → PUT /v1/cart → END`

| Step | Status |
| --- | --- |
| Live nearby search | ⚠️ Partial (explore mock) |
| Vendor by UUID/code | ✅ Working |
| Catalogue / product GET | ✅ Working |
| Add to cart API | ✅ Working if authenticated |
| Mock product rails | ⚠️ Partial |

**First gap:** Search explore/recents still `SearchMockData`.

## 4. Single-vendor checkout

`START → cart → checkout → address → fulfillment → POST /v1/orders → confirmation`

| Step | Status |
| --- | --- |
| Server cart | ✅ Working |
| Address APIs | ✅ Working |
| Pickup / vendor delivery / partner | ⚠️ Partner is fee-only |
| Create order + snapshot | ✅ Working |
| Coupon / tax / platform fee | ⚠️ Partial (0 fees; coupon not sent) |

**First gap:** checkout payment enum is Direct UPI only; coupons not attached.

## 5. Multi-vendor checkout

`START → items from two shops → split pay/settle → END`

❌ Missing at first step. Backend cart is single `vendorId`. PRD currently forbids this.

## 6. Razorpay payment

`START → create order RAZORPAY → provider order → checkout SDK → webhook capture → CONFIRMED/CAPTURED → END`

| Step | Status |
| --- | --- |
| Customer Razorpay UI | ❌ Missing |
| Real Razorpay order API | ❌ Missing (IDs fabricated) |
| Checkout SDK | ❌ Missing |
| Webhook | ❌ Missing |
| Refund on reject | ❌ Missing |

**First gap:** `createRazorpayOrder` does not talk to Razorpay.

## 7. Direct UPI payment

`START → order DIRECT_UPI PENDING_VENDOR_ACCEPTANCE → vendor accept → GET instructions → UPI app → screenshot → customer confirm → vendor confirm → fulfill`

| Step | Status |
| --- | --- |
| Hide UPI until accept | ✅ Working |
| Deep link + amount | ✅ Working |
| Screenshot media | ⚠️ Local disk |
| Dual confirmation | ✅ Working |
| 15-min dispute | ⚠️ Only on subsequent reads |
| Notify parties | ⚠️ DB notification only |

**First gap after core handshake:** no push/WhatsApp; dispute/expiry not scheduled.

## 8. COD

`START → select COD → accept → fulfill → collect → float`

❌ Missing at customer select (`CheckoutPaymentMethod` is `upi` only). Backend would accept `COD` if sent.

## 9. Vendor receives order

`START → order created → vendor list pending → open detail`

| Step | Status |
| --- | --- |
| `GET /vendors/me/orders` | ✅ Working |
| In-app list | ✅ Working |
| WhatsApp / FCM | ❌ Missing |

**First gap:** WhatsApp/FCM fanout.

## 10. Vendor accepts / rejects

`START → POST accept|reject → customer order updates`

| Step | Status |
| --- | --- |
| HTTP accept/reject | ✅ Working |
| Status history | ✅ Working |
| WhatsApp interactive | ❌ Missing |
| Razorpay refund on reject | ❌ Missing |

**First gap vs PRD:** WhatsApp ACCEPT/REJECT webhook.

## 11. Order expiry

`START → 5 min no accept → EXPIRED → notify`

| Step | Status |
| --- | --- |
| `expiresAt` set | ✅ Working |
| Expire on GET/list | ✅ Working |
| Background job | ❌ Missing |
| Customer live timer push | ❌ Missing |

**First gap:** no scheduler; order sits pending until a read.

## 12. Order preparation

`START → CONFIRMED + payment rules → PACKING → …`

| Step | Status |
| --- | --- |
| Vendor status POST | ✅ Working |
| Block packing until UPI confirmed / Razorpay captured | ✅ For Direct UPI/COD rules |
| Razorpay captured | ❌ Never happens |

**First gap for platform-pay vendors:** capture never occurs.

## 13. Delivery

`START → OUT_FOR_DELIVERY → rider → delivered`

| Step | Status |
| --- | --- |
| Status transition | ✅ Working |
| Rider name/phone | ✅ Working |
| Partner assignment | ❌ Missing |
| Live tracking | ❌ Missing |

**First gap:** platform assignment.

## 14. Order completion

`START → DELIVERED → COMPLETED → review eligible`

| Step | Status |
| --- | --- |
| Status COMPLETED | ✅ Working |
| Review API | ✅ Exists |
| App calls review API | ❌ Missing |
| Rating aggregation | ❌ Missing |

**First gap:** Flutter `submitReview` is local.

## 15. Refund

`START → reject/cancel captured pay → provider refund → ledger → REFUNDED`

❌ Missing at refund API/table. First step does not exist.

## 16. Dispute

`START → customer paid / vendor deny or timeout → DISPUTED → 15 min → CANCELLED or resolve`

| Step | Status |
| --- | --- |
| Deny → disputed | ✅ Working |
| Timeout on read | ⚠️ Partial |
| Admin resolve | ❌ Missing |
| Evidence beyond screenshot | ❌ Missing |

**First gap:** no admin dispute queue.

## 17. Coupon application

`START → code → POST /coupons/validate → createOrder couponCode → redemption`

| Step | Status |
| --- | --- |
| Vendor creates coupon | ✅ Working |
| Validate API | ✅ Working |
| Customer sends code | ❌ Missing |
| Platform coupon vs UPI | ✅ Enforced if used |

**First gap:** checkout never sends `couponCode`.

## 18. Vendor product creation

`START → add item → POST /vendors/me/products → visible in catalogue`

✅ Working for manual SKUs (price/MRP/availability).  
❌ Master catalogue / menu upload / Billing Baba.

**First gap vs PRD listing paths:** master catalogue.

## 19. Vendor inventory update

`START → PATCH inventory/availability → customer sees OOS`

✅ Working for the toggled product.  
❌ Bulk and restock-notify.

## 20. WhatsApp order flow

`START → order → WA template → vendor ACCEPT/REJECT button → signed webhook → state change`

❌ Missing at template send. In-app + SSE used instead.

## 21. FCM notification flow

`START → register device → outbox → FCM → tap → order`

❌ Missing (`user_devices` / FCM send never implemented).

## 22. Vendor advertising

`START → choose product → pay → campaign live → labelled results`

❌ Missing. Only `vendors.is_sponsored` seed flag + mock Growth UI.

## 23. Ad wallet

`START → top-up → balance → debit → receipt`

❌ Missing (mock ₹500).

## 24. Jobs

`START → vendor POST job (≤₹20k) → GET /jobs geo → apply`

| Step | Status |
| --- | --- |
| Create + salary cap | ✅ Working |
| List geo | ⚠️ Jobs without coords always included |
| Apply | ✅ Working |
| Mock fallback on error | ⚠️ Broken for production |
| WhatsApp apply | ❌ Missing |

**First gap:** error path shows fake jobs.

## 25. Services

`START → discover SERVICE_PROVIDER → select slot → book`

⚠️ Discovery exists. ❌ `POST /service-bookings` missing. Slot UI is mock.

## 26. Dining / table booking

`START → food vendor → POST /table-bookings → vendor confirms`

⚠️ Create works. ❌ Vendor confirm/cancel UI and tax transparency.

## 27. AI visual search

`START → camera → identify SKU → nearby in-stock`

❌ Mock Unsplash results only.

## 28. Restock request

`START → OOS product → POST restock → vendor demand → restock → notify`

❌ Customer UI not calling API. Backend insert only. Notify missing.

---

# Frontend ↔ Backend integration audit

## Important APIs

| API | Backend Exists | Frontend Calls It | Auth | DB | Tested | Status |
| --- | --- | --- | --- | --- | --- | --- |
| `POST /v1/auth/login` | Yes | Customer MSG91 | Public | users/sessions | api.test.ts | 🟡 |
| `POST /v1/auth/vendor/login` | Yes | Vendor MSG91 | Public | users | api.test.ts | 🟡 |
| `POST /v1/auth/otp/request` | Yes (throws) | Customer | Public | unused | expects throw | ⚠️ |
| `POST /v1/auth/otp/verify` | Yes (throws) | Customer | Public | unused | — | ⚠️ |
| `POST /v1/auth/vendor/otp/*` | Yes (dev OTP) | Vendor | Public | users | vendor tests | 🟡 |
| `POST /v1/auth/refresh` | Yes | Both Dio interceptors | Public | sessions | — | 🟢 |
| `POST /v1/auth/logout` | Yes | Both | Public | sessions | — | 🟢 |
| `GET/PATCH /v1/me` | Yes | Customer profile | JWT | users | api.test.ts | 🟢 |
| `CRUD /v1/me/addresses` | Yes | Profile | JWT | user_addresses | integration | 🟢 |
| `CRUD /v1/me/favorites` | Yes | Profile | JWT | favorites | — | 🟢 |
| `GET /v1/discovery` | Yes | Customer | Optional JWT | vendors | api.test.ts | 🟡 |
| `GET /v1/categories` | Yes | Customer | Public | categories | api.test.ts | 🟢 |
| `GET /v1/search` | Yes | **No** | Public | products/vendors | — | 🟣 unused |
| `GET /v1/vendors/:id` | Yes | Customer | Public | vendors | api.test.ts | 🟢 |
| `GET /v1/vendors/by-code/:id` | Yes | Customer QR/non-UUID | Public | vendors | — | 🟢 |
| `GET /v1/vendors/:id/storefront\|catalogue\|products\|services` | Yes | Customer catalog | Public | catalog | api.test.ts | 🟢 |
| `GET /v1/products/:id` | Yes | Customer | Public | products + history | api.test.ts | 🟡 (UI ignores history) |
| `POST /v1/products/:id/restock-requests` | Yes | **No** | JWT | restock_requests | — | 🟣 |
| `GET/PUT /v1/cart` | Yes | Customer | JWT | carts | orders.test.ts | 🟢 |
| `POST /v1/orders` | Yes | Checkout | JWT | orders | orders/direct-upi tests | 🟡 |
| `GET /v1/orders` | Yes | Orders list | JWT | orders | — | ⚠️ mock fallback |
| `GET /v1/orders/:id` | Yes | Detail + checkout poll | JWT | orders | direct-upi.test.ts | 🟢 |
| `POST /v1/orders/:id/cancel` | Yes | **No** | JWT | orders | — | 🟣 |
| `POST /v1/orders/:id/payment-confirmations` | Yes | Customer + vendor | JWT | payments | direct-upi.test.ts | 🟢 |
| `POST /v1/orders/:id/reviews` | Yes | **No** | JWT | reviews | — | 🟣 |
| `POST /v1/payments/razorpay/orders` | Yes (fake) | **No** | JWT | payments | — | ⚠️ |
| `POST /v1/payments/direct-upi/instructions` | Yes | Checkout | JWT | profiles | direct-upi.test.ts | 🟢 |
| `POST /v1/coupons/validate` | Yes | **No** | JWT | coupons | — | 🟣 |
| `GET/POST /v1/vendors/me*` | Yes | Vendor app | JWT+vendor | vendors | vendor-catalog.test.ts | 🟡 |
| `POST /v1/vendors/:vid/orders/:oid/accept\|reject\|status` | Yes | Vendor app | JWT+owner | orders | orders.test.ts | 🟢 |
| `PATCH /v1/vendors/me/orders/:id/rider` | Yes | Vendor app | JWT | orders | — | 🟢 |
| `GET/POST /v1/conversations*` | Yes | Both apps | JWT | messaging | messaging.test.ts | 🟢 (anti-PRD) |
| `GET /v1/notifications` | Yes | **No** | JWT | notifications | — | 🟣 |
| `GET/POST /v1/jobs*` | Yes | Customer list/apply; vendor CRUD | mixed | jobs | — | 🟡 |
| `POST /v1/table-bookings` | Yes | Food widgets | JWT | table_bookings | — | 🟡 |
| `GET /v1/table-bookings` | Yes | **No** | JWT | table_bookings | — | 🟣 |
| `GET /v1/services` | Yes | **No** (uses discovery instead) | Public | services | — | 🟣 |
| `POST /v1/media/upload-intents` | Yes | UPI screenshot + vendor media | JWT | media_assets | — | 🟡 |
| `POST /v1/dev/relocate-vendors` | Yes non-prod | Customer `seed_location_sync.dart` | None | vendors | — | ⚠️ unauthenticated seed mover |
| `POST /v1/webhooks/*` | **No** | N/A | N/A | N/A | N/A | 🔴 |
| `POST /v1/admin/*` | **No** | Admin placeholder | N/A | N/A | N/A | 🔴 |

## Integration defects

**APIs implemented but unused:** `/v1/search`, restock, cancel, reviews, coupon validate, Razorpay orders, notifications, GET table-bookings, GET `/v1/services`.

**UI calling nonexistent APIs:** report seller, Premium upgrade, ad wallet top-up, Billing Baba connect, visual search identify, customer wallet.

**Wrong / incomplete models:** cart `couponApplied` local bool; reviews in `OrdersState.reviews` memory; checkout payment only `DIRECT_UPI`; jobs/orders/home mock fallbacks.

**Auth gaps:** `/v1/dev/relocate-vendors` has no auth (non-prod only). CORS defaults to `origin: true` if `CORS_ORIGINS` empty. JWT HS256 default secret `dev-only-change-in-production`.

**Hardcoded / dummy:** Razorpay placeholder key; fabricated `rzp_order_` ids; `PARTNER_DELIVERY_FEE_MINOR = 4900`; Growth ads ₹500; profile wallet ₹650; `CheckoutConstants.standardDeliveryFee = 49` may diverge from server; vendor QR preview payload.

**TODOs / stubs:** `apps/vendor-app/lib/core/routing/app_router.dart` is a stub comment (shell navigation is custom); admin/vendor-web home placeholders.

---

# Database audit

Implemented tables (migrations `0000`–`0006`):  
`users`, `user_addresses`, `otp_challenges`, `auth_sessions`, `categories`, `vendors`, `vendor_operating_hours`, `vendor_payment_profiles`, `favorites`, `catalog_sections`, `products`, `inventory`, `product_price_history`, `product_highlights`, `services`, `jobs`, `job_applications`, `restock_requests`, `carts`, `cart_items`, `orders`, `order_items`, `order_status_history`, `payments`, `reviews`, `idempotency_keys`, `coupons`, `coupon_redemptions`, `notifications`, `media_assets`, `conversations`, `messages`, `table_bookings`.

## Missing vs `docs/DATABASE.md` / PRD

| Planned | Status |
| --- | --- |
| `user_devices` (FCM) | Missing |
| `vendor_members` (multi-user vendor) | Missing — owner-only `ownerUserId` |
| `vendor_integrations` | Missing |
| `master_products` | Missing |
| `reports` | Missing |
| `refunds`, `payment_events` | Missing |
| `delivery_partners`, `deliveries`, `delivery_status_history` | Missing |
| `wallets`, `wallet_transactions`, `ledger_entries`, `settlements` | Missing |
| `vendor_offers` (time-bound) | Missing (coupons only) |
| `ad_products`, `advertisements`, `ad_wallets`, `ad_events` | Missing |
| `service_bookings` | Missing |
| `whatsapp_events`, `notification_deliveries` | Missing |
| `subscription_plans`, `subscriptions` | Missing |
| `admin_users`, `audit_logs` | Missing |

## Schema issues

- Money: product/order amounts are `numeric(12,2)` (good). API money is paise integers (good). Address lat/lng stored as **varchar**, vendor lat/lng as numeric.
- `orders.coupon_id` has **no FK** to `coupons`.
- `restock_requests` status is varchar, not the `restock_status` enum; no unique (user, product).
- `payments.status` is varchar, not enum.
- No PostGIS; bbox + Haversine only. Index on `(latitude, longitude)` exists.
- Reviews do not update `vendors.rating_average`.
- `conversations` unique (customer, vendor) — cannot have multiple order threads per pair.
- Media stored on local disk; `media_assets` not namespaced to object storage.
- No check constraints for money ≥ 0 beyond app validation.
- Unused in API: `otp_challenges` in the MSG91 path; `product_highlights` lightly used; `jobs.is_boosted`.

---

# Mock / dummy data audit

Production-blocking (Flutter still uses these when `USE_API` is true, on error, or for adjacent UI):

| Location | Issue |
| --- | --- |
| `apps/customer-app/lib/features/orders/presentation/orders_screen.dart` | Past orders `orElse: () => OrdersMockData.pastOrders` |
| `apps/customer-app/lib/features/home/presentation/home_screen.dart` | Empty sponsored → `HomeMockData.sponsoredBanners` |
| `apps/customer-app/lib/features/jobs/application/jobs_provider.dart` | `on Object { return JobsMockData.listings; }` |
| `apps/customer-app/lib/features/shops/presentation/shop_detail_screen.dart` | API error → `_buildMockDetailView()` |
| `apps/customer-app/lib/features/search/data/search_mock_data.dart` | Explore/recents/sponsored products |
| `apps/customer-app/lib/features/cart/application/cart_provider.dart` | `CartMockData.initialItems` when API off; coupon local |
| `apps/customer-app/lib/features/orders/application/orders_provider.dart` | `submitReview` local; delivery **simulation timer** when API off |
| `apps/customer-app/lib/features/profile/data/profile_mock_data.dart` | Fake wallet/transactions |
| `apps/customer-app/lib/features/visual_search/data/visual_search_mock_data.dart` | Fake nearest shops |
| `apps/customer-app/lib/features/food/data/food_mock_data.dart` | Dining fallback |
| `apps/customer-app/lib/features/services/data/services_mock_data.dart` | Slot dates |
| `apps/vendor-app/lib/features/growth/domain/growth_ads.dart` | Entire ads wallet is preview |
| `apps/vendor-app/lib/features/store/domain/shop_qr.dart` | “Local preview until QR APIs are wired” |
| `backend/src/services/order.service.ts` | `rzp_test_placeholder`; fabricated Razorpay ids |
| `backend/src/config/index.ts` | Default JWT secrets |
| `backend/src/db/seed.ts` | Seed vendors/products (OK for local; must not leak to prod discovery without flags) |
| `backend/tests/api.test.ts` | Dummy MSG91 token — tests only |

---

# Security & production readiness

| Area | Finding |
| --- | --- |
| Authentication | JWT access + hashed refresh sessions. Customer OTP server path disabled. Vendor OTP `DEV_OTP_CODE` (default `123456`) in non-prod. |
| Authorization | `authenticate` + `requireVendor` + `requireVendorOwnership`. Order GET allows owner fallback. Non-prod vendors **without** `ownerUserId` skip ownership (`assertVendorOwnership`). |
| Role separation | Login binds phone to CUSTOMER vs VENDOR; cross-role login 401. No delivery/admin roles in routes. |
| JWT | HS256; default secret in source. Access TTL 7 days in non-production. `jwtRefreshSecret` configured but refresh tokens are random hashed strings, not JWTs. |
| Validation | Zod on most bodies/queries. Restock insert has no uniqueness / rate limit. |
| Secrets | Env-based; defaults for JWT are unsafe. WhatsApp/FCM/Razorpay/object-storage keys unused. Never commit `.env` (rule exists). |
| Payment verification | Direct UPI is honor-system + screenshot. Razorpay unverified. |
| Webhooks | None; no signature verification. |
| Database | Server-only URL. No RLS mentioned. Dev relocate endpoint mutates vendor coordinates without auth. |
| Media | Authz for screenshots via vendorId query; stored on disk; no antivirus. |
| Logging | Fastify logger; 5xx masked in production. Need to confirm order payloads never log UPI/screenshot bytes (code does not obviously log them). |
| Rate limiting | **None** (`otpMaxRequestsPerHour` is config only). No `@fastify/rate-limit`, no helmet. |
| CORS | Empty allowlist → reflect any origin with credentials. |
| Idempotency | Order create honors `Idempotency-Key`. Flutter key includes timestamp → **new key every tap** (retries create duplicates). |

**Not production-ready** for money, PII at scale, or untrusted clients.

---

# Remaining Work

### P0 — Critical

| Task | Module | Status | Missing | Likely files | Dependencies | Priority | Size |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Stop mock data in live API mode (orders, jobs, shops, ads banners) | Customer | ⚠️ | Guard every `orElse` / catch | `orders_screen.dart`, `jobs_provider.dart`, `shop_detail_screen.dart`, `home_screen.dart` | None | P0 | M |
| WhatsApp Business order routing + signed ACCEPT/REJECT webhook | Comms | 🔴 | Templates, webhook, idempotency | new `whatsapp.service.ts`, `v1.routes.ts`, schema `whatsapp_events` | Meta app, vendor numbers | P0 | L |
| Real Razorpay order + webhook signature + capture before fulfill | Payments | ⚠️ | Provider SDK, `/webhooks/razorpay` | `order.service.ts`, new webhook route, `payments` | Razorpay keys | P0 | L |
| Refunds on reject/expire for captured payments | Payments | 🔴 | `refunds` table + provider refund | `order.service.ts`, new repo | Razorpay | P0 | M |
| Admin verification (no auto-verify in prod) | Admin | 🔴 | Admin auth + verify API + UI | `admin-panel`, new admin routes | Admin identity | P0 | L |
| Fix OTP fallback or remove dead client calls | Auth | ⚠️ | Align Flutter with MSG91-only or implement hashed OTP | `auth.service.ts`, `auth_repository_impl.dart` | MSG91 | P0 | S |
| Scheduled 5-minute expiry + Direct UPI dispute worker | Orders | 🟡 | Outbox/poller | `order.service.ts`, new worker | DB | P0 | M |
| Production secrets / CORS / rate limits / JWT secret required | Security | 🟡 | Fail boot if default secret; helmet; rate limit auth | `app.ts`, `config/index.ts` | None | P0 | S |
| Checkout `Idempotency-Key` stable per attempt | Orders | ⚠️ | Client key = cart hash, not timestamp | `checkout_order_repository.dart` | None | P0 | S |
| Object storage for media (not local disk) | Media | 🟡 | S3-compatible put/get | `media.service.ts` | Railway bucket | P0 | M |

### P1 — High

| Task | Module | Status | Missing | Likely files | Dependencies | Priority | Size |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Enforce 10-seller rule server-side | Discovery | 🟡 | 3 fav + 3 ads + 3 organic | `discovery.service.ts` | Favorites, ads or flags | P1 | M |
| Default / chips for 50–500 m radii | Discovery | 🟡 | UI + query | `discovery_provider.dart`, shops filters | C04 | P1 | S |
| Wire reviews API + recompute vendor rating | Trust | 🟡 | Flutter POST; SQL aggregate | `orders_provider.dart`, `order.service.ts` | C16 | P1 | S |
| Report seller API + admin queue | Trust | 🔵 | `reports` table | new repo/routes, admin-panel | X01 | P1 | M |
| Customer coupon at checkout | Coupons | 🟡 | Send `couponCode`; apply FREE_DELIVERY to fee | `checkout_screen.dart`, `createOrder` | O01 | P1 | S |
| COD in checkout + cash tracking | Payments | 🟣 | UI + float rules | `checkout_constants.dart`, order service | D09 | P1 | M |
| FCM device register + send on order events | Comms | 🔴 | `user_devices`, worker | new fcm adapter | Firebase | P1 | L |
| Notification inbox in both apps | Comms | 🟣 | Call `/v1/notifications` | new Flutter providers | M02 | P1 | S |
| BUSY status in vendor app | Vendor | 🟡 | Third state | `vendor_profile_provider.dart` | None | P1 | S |
| Cancel order in customer app | Orders | 🟣 | Call `/cancel` | `order_detail_screen.dart` | None | P1 | S |
| Price history UI | Catalog | 🟣 | Chart from product payload | product detail widgets | C14 | P1 | S |
| Restock request UI + notify on restock | Catalog | 🟣 | Unique constraint + notify | product UI, `updateInventory` | AI03 | P1 | M |
| Partner delivery assignment (even manual admin) | Delivery | 🔴 | `deliveries` | order + admin | D05 | P1 | L |
| Jobs: remove mock fallback; WhatsApp apply | Jobs | 🟡 | Error states; wa.me | `jobs_provider.dart` | S01 | P1 | S |

### P2 — Medium

| Task | Module | Status | Missing | Likely files | Dependencies | Priority | Size |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Master catalogue | Catalog | 🔴 | `master_products` + attach | schema + vendor catalog | K01 | P2 | L |
| Bulk availability | Vendor | 🔴 | Endpoint + UI | vendor-catalog | V09 | P2 | M |
| Menu photo upload → WhatsApp request | Catalog | 🔴 | Media + template | vendor + whatsapp | K04, M01 | P2 | L |
| Service bookings | Services | 🔴 | `service_bookings` + slots | verticals | S02 | P2 | L |
| Table booking vendor confirm/cancel | Dining | 🟡 | PATCH status + UI | verticals, vendor-app | S05 | P2 | M |
| Vendor-web real dashboard | Vendor web | 🟡 | Auth, orders, catalog | `apps/vendor-web` | Vendor APIs | P2 | L |
| Tax / platform fee engine | Checkout | 🟡 | Policy + ledger | `createOrder` | F01 | P2 | M |
| Printable server QR | Vendor | 🟡 | Signed payload | shop_qr + API | V13 | P2 | S |
| Replace internal chat with WA deep links only | Comms | 🟡 | Product decision | messaging vs wa.me | PRD | P2 | M |

### P3 — Future

| Task | Module | Status | Missing | Size |
| --- | --- | --- | --- | --- |
| Ad wallet, campaigns, impression/click tracking | Ads | 🔴 | L |
| Bid/proximity/rating ads ranking | Ads | 🔴 | L |
| Settlement wallets + Razorpay payouts | Financial | 🔴 | L |
| Delivery partner app + COD float | Delivery | 🔴 | L |
| Billing Baba sync | Catalog | 🔵 | L |
| Local events / ticketing | Verticals | 🔴 | L |
| AI visual search + image enhance | AI | 🔵/🔴 | L |
| Multi-vendor universal cart | Cart | 🔴 | L |
| Customer Premium entitlements | Monetization | 🔵 | M |
| Subscriptions / vendor SaaS | Monetization | 🔴 | L |

---

# MVP vs Future

PRD §9: Phase 1 = hyperlocal retail + late-night + WhatsApp routing; Phase 2 = Jobs + payments + settlement/offers; Phase 3 = Services + dining + experiences + self-serve growth.

### MVP (Phase 1)

Required: GPS 50 m discovery, catalogue, live/late-night status, vendor onboarding, order **request answered on WhatsApp**, filters, trust basics.

| Feature | Status |
| --- | --- |
| Customer auth | 🟡 |
| GPS + 50 m discovery | 🟡 (API can, product defaults 5 km) |
| Search + categories | 🟡 |
| 10-seller rule | 🟡 |
| Vendor onboarding / storefront / hours / late-night | 🟡 |
| Catalogue + inventory + quick add | 🟡 |
| Order request in-app | 🟡 |
| **WhatsApp order routing** | 🔴 |
| FCM secondary | 🔴 |

**MVP is blocked on WhatsApp routing and mock-data leakage.** In-app chat is not an acceptable substitute per PRD §1 / §8.

### Phase 2

| Feature | Status |
| --- | --- |
| Jobs | 🟡 |
| Razorpay | ⚠️ |
| Direct UPI | 🟡 (closest to done) |
| COD | 🟣 |
| Basic settlement / offers | 🔴 / 🟡 coupons |
| Refunds / ledgers | 🔴 |

### Phase 3

| Feature | Status |
| --- | --- |
| Services bookings | 🔴/🟡 discovery only |
| Dining + table booking | 🟡 |
| Local events | 🔴 |
| Self-serve ads / growth | 🔵 mock |

### Future / advanced

AI visual search, image enhancement, Billing Baba, universal cart, Premium, delivery-partner platform, bid ads.

---

# Final answers

1. **Overall completion: 29%**
2. **MVP (Phase 1) completion: 38%**
3. **Top 10 missing features**
   1. WhatsApp Business order routing + ACCEPT/REJECT webhook  
   2. Razorpay capture webhook + real provider orders  
   3. Refunds + payment_events  
   4. Financial ledgers, wallets, settlements, payouts  
   5. Admin panel (verification, reports, disputes)  
   6. Delivery partners, assignment, COD float  
   7. Ad wallet / campaigns / tracking  
   8. FCM + device registry  
   9. Master catalogue + Billing Baba  
   10. Reports table + service bookings + events  
4. **Top 10 broken (or production-unsafe) features**
   1. Razorpay `createRazorpayOrder` fabricates IDs and placeholder keys  
   2. Customer `POST /v1/auth/otp/*` always errors while the app still calls them  
   3. Orders screen injects `OrdersMockData.pastOrders` on loading/error  
   4. Jobs list returns `JobsMockData` on any API exception  
   5. Shop detail falls back to `ShopsMockData` on error  
   6. Home sponsored banners fall back to `HomeMockData`  
   7. Checkout idempotency key includes `DateTime.now()` (duplicate orders)  
   8. Review submit never hits `/reviews`  
   9. Coupon apply never hits `/coupons/validate` or `couponCode`  
   10. Unauthenticated `POST /v1/dev/relocate-vendors` + default JWT secret  
5. **Top 10 highest-priority tasks**
   1. Strip mock fallbacks from API mode  
   2. WhatsApp templates + webhook  
   3. Razorpay SDK + signed webhook + refunds  
   4. Admin verification  
   5. Expiry/dispute worker  
   6. Lock down JWT/CORS/rate limits/dev routes  
   7. Stable checkout idempotency  
   8. Object storage for screenshots  
   9. Wire reviews + reports  
   10. 10-seller + 50 m default discovery  
6. **Recommended implementation order**
   1. Production hygiene: mocks off, secrets, CORS, rate limits, idempotency, media storage  
   2. Phase 1 hole: WhatsApp order notify + accept/reject (keep HTTP as source of truth)  
   3. Discovery correctness: 50 m UX, 10-seller server mix, late-night entry  
   4. Trust: reviews API, report API, rating recompute  
   5. Direct UPI hardening: scheduler, notifications, vendor-web claims  
   6. Phase 2 payments: Razorpay + webhook + refunds; then COD  
   7. Coupons at checkout; free-delivery math  
   8. Jobs without mocks; WhatsApp apply  
   9. Admin panel: verify vendors, moderate reports, disputes  
   10. Ledgers/wallets/settlements before any payout  
   11. FCM  
   12. Delivery partner domain  
   13. Ads wallet  
   14. Master catalogue / Billing Baba  
   15. Services slots, dining ops, events, AI  

Do not treat a polished Flutter screen as done. The only flows with genuine backend+DB tests approaching E2E are **MSG91/dev login, discovery, vendor catalogue, single-vendor cart, Direct UPI dual confirmation, and in-app messaging**. Everything else is partial, mocked, or absent.

---

# Implementation Update — 2026-08-26

This section documents work completed in the 2026-08-26 implementation pass. **Razorpay, wallets, ledgers, settlements, and payouts were intentionally excluded** per scope.

## Revised completion estimate

| Metric | Before | After (honest) |
| --- | ---: | ---: |
| Overall completion | 29% | **~52%** |
| MVP (Phase 1) completion | 38% | **~61%** |
| Backend | 42% | **~68%** |
| Customer app (API mode) | 41% | **~58%** |
| Notifications | 12% | **~45%** |
| Admin | 0% | **~40%** |

Many items moved from NOT IMPLEMENTED → PARTIAL. Few are marked COMPLETE unless verified end-to-end with live credentials.

## Implemented in this pass

### Production & integration cleanup
- Removed API-mode mock fallbacks (orders, jobs, home products, shop detail)
- Stable checkout `Idempotency-Key` (cart hash, not timestamp)
- Production config validation — fails boot on default JWT / missing CORS in production
- Dev relocate endpoint secured with `DEV_RELOCATE_SECRET` header
- Object storage path in `MediaService` when S3-compatible env is configured

### Direct UPI + orders
- Background `OrderSchedulerService` (30s) expires pending orders + resolves expired Direct UPI disputes
- Vendor rating recompute after review submission
- Notification dispatch on all order lifecycle events

### WhatsApp Business ordering
- `WhatsAppService` — interactive ACCEPT/REJECT template send on order create
- `POST /v1/webhooks/whatsapp` with signature verification + idempotent `whatsapp_events` store

### Notifications
- `user_devices` table + `POST/DELETE /v1/me/devices`
- `NotificationDispatchService` — in-app + FCM + optional WhatsApp text fallback

### Discovery
- Server-side 10-seller assembly (3 favorites + 3 sponsored + 3 organic + remainder)
- Customer home default radius **50 m**

### Trust & reports
- `reports` table + `POST /v1/reports`
- Admin report queue + resolve API
- Customer review submit wired to `POST /v1/orders/:id/reviews`

### Verticals
- `service_bookings` + customer/vendor booking APIs
- Table booking vendor status PATCH
- `local_events` + `GET /v1/events` (discovery only)

### Vendor / ads / catalogue / AI
- Bulk availability endpoint; restock notify on inventory update
- Billing Baba integration abstraction
- Ad campaigns + impression/click tracking (no wallet)
- Master catalogue search; visual search backend abstraction

### Admin
- Admin auth, verification, reports, disputed orders APIs
- Next.js admin panel UI (`apps/admin-panel/src/app/page.tsx`)

## Still remaining (not end-to-end)

- FCM device registration in Flutter apps
- WhatsApp E2E (needs Meta credentials)
- Real coupon validate/apply UX (currently `NAZDIK10` placeholder)
- Customer notification inbox UI
- Vendor web dashboard
- Search/categories/visual-search mock surfaces in customer app
- Service booking + dining Flutter screens
- COD checkout UI
- Rate limiting / helmet
- Platform delivery partners

## DB migration

- `backend/drizzle/0007_platform_features.sql`

## External credentials required

`WHATSAPP_*`, `FCM_*`, `OBJECT_STORAGE_*`, `ADMIN_PHONES`, `JWT_SECRET`, `JWT_REFRESH_SECRET`, `CORS_ORIGINS`, Billing Baba API, visual search AI provider

## Build / test status

| Check | Result |
| --- | --- |
| Backend `tsc` (src) | Pass |
| `bun test` direct-upi | Pass (3/3) |
| `bun test` health | Fail (DB timeout) |
| Flutter analyze | Ran (deps resolved) |
