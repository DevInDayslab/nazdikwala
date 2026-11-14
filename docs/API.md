# Nazdikwala API Specification

## Status, base URL, and conventions

This is the contract for the single Fastify REST API. **Implemented now** means present in `backend/src`; **planned target** describes the approved interface and must not be treated as deployed until implemented and tested.

| Environment | Base URL |
|---|---|
| Local API | `http://localhost:8080` by default; the actual port is `PORT` |
| Production | Railway API public domain (set per environment) |

All feature routes are versioned under `/v1`. JSON requests use `Content-Type: application/json`; media uploads use short-lived object-storage URLs obtained from the API. Timestamps are ISO 8601 UTC strings; IDs are UUIDs; money is integer minor units (paise) with currency `INR`; coordinates use WGS84 decimal degrees.

Successful responses return the resource or `{ "data": ... }` for list/meta results. Errors follow the Fastify shape currently used by the API:

```json
{ "statusCode": 400, "error": "Bad Request", "message": "Validation failed" }
```

Integration and auth failures add a top-level machine-readable `code` (for example `LINK_CHALLENGE_INVALID`, `BILLING_BABA_PEER_UNREACHABLE`). Some integration errors also include `retryable` (boolean).

Clients should supply `Idempotency-Key` for order/payment/wallet/refund mutations and `X-Request-Id` for tracing. Pagination uses `limit` (1-100), `cursor`, and a response `nextCursor`.

## Authentication and authorization - planned target

`Authorization: Bearer <access-token>` is required except where marked public. Tokens identify an actor and roles: `customer`, `vendor_member`, `delivery_partner`, or `admin`. Authorization is both role- and resource-based; a vendor member is restricted to their vendor, a customer to their own order/cart/profile, and admin actions are audited.

Planned auth endpoints:

| Method and path | Purpose |
|---|---|
| `POST /v1/auth/login` | Exchange MSG91 widget token for access/refresh session |
| `POST /v1/auth/google` | Exchange Google ID token for access/refresh session |
| `POST /v1/auth/otp/request` | Request OTP for supported login channel |
| `POST /v1/auth/otp/verify` | Verify OTP and issue access/refresh tokens |
| `POST /v1/auth/refresh` | Rotate refresh token |
| `POST /v1/auth/logout` | Revoke current refresh session |
| `GET /v1/me` | Return current profile and entitlements. Includes `ordersCount`, the customer's stored count of placed orders. |
| `PATCH /v1/me` | Update name, email, gender, date of birth, notification prefs, or `profileImageUrl`. Photo must be an uploaded `profile_image` media path (`/v1/media/{id}/content`). Vendors see the same URL as `customerPhotoUrl` / `customer.imageUrl` on orders and `customerImageUrl` on chats. |

`POST /v1/auth/login` request body:

```json
{
  "access_token": "<msg91-widget-access-token>",
  "phone": "9876543210"
}
```

`POST /v1/auth/google` request body:

```json
{
  "idToken": "<google-id-token>",
  "phone": "9876543210"
}
```

`phone` is optional. Without a phone, the API finds or creates a customer from the Google email. With a phone, it also links that number to the account. Configure allowed OAuth client IDs via `GOOGLE_CLIENT_IDS`.

## Implemented/current endpoints

### `GET /health`

Public Railway health check and local diagnostic endpoint. It is the only application endpoint currently implemented.

Response without database configuration:

```json
{ "status": "ok", "environment": "development" }
```

When `DATABASE_URL` is configured, it also performs `select 1` and returns `"database": "connected"` or `"error"`.

```json
{ "status": "ok", "environment": "production", "database": "connected" }
```

## Planned target endpoints

### Discovery, vendors, and catalogue

| Method and path | Auth | Purpose |
|---|---|---|
| `GET /v1/discovery` | customer | Nearby search. Query: `lat`, `lng`, `radiusMeters`, `query`, `category`, `openNow`, `lateNight`, `minRating`, `surface` (`home` \| `search`), pagination. Enforces sponsored/result caps. Free users are capped at 5 km; search (`surface=search` or a typed `query`) returns the 10 nearest shops (`total` is the in-radius count, no `nextCursor`). Premium users receive all shops within the requested radius (50–50000 m; client default 25 km). |
| `GET /v1/discovery/trending` | public/customer | Nearby trending queries derived from live catalog and categories. |
| `GET /v1/vendors/{vendorId}` | public/customer | Public storefront and trust metrics. |
| `GET /v1/vendors/by-code/{nazdikwalaId}` | public/customer | Resolve unique printed ID/QR payload. |
| `POST /v1/vendors` | vendor/admin | Create vendor organization/onboarding application. |
| `PATCH /v1/vendors/{vendorId}` | vendor owner/admin | Update profile, address, service area, hours, fulfillment configuration. |
| `PATCH /v1/vendors/{vendorId}/status` | vendor member | Set `open`, `closed`, or `busy` and late-night availability. |
| `GET /v1/vendors/{vendorId}/products` | public/customer | Visible catalogue with availability and price. |
| `GET /v1/vendors/me/products` | vendor member | List the vendor's products. Response `{ data, sections }` includes `catalogSectionName` on each product and the vendor's catalog sections. |
| `GET /v1/vendors/me/catalog-sections` | vendor member | List vendor catalog sections (menu categories such as Snacks). |
| `POST /v1/vendors/me/catalog-sections` | vendor member | Create a catalog section. Body `{ name, imageUrl? }`. Idempotent on the same name. |
| `PUT /v1/vendors/me/catalog-sections/order` | vendor member | Reorder sections for the shop catalogue. Body `{ sectionIds: uuid[] }` (every active section once). |
| `PATCH /v1/vendors/me/catalog-sections/{sectionId}` | vendor member | Update section `name` and/or `imageUrl`. |
| `DELETE /v1/vendors/me/catalog-sections/{sectionId}` | vendor member | Soft-delete a section. Products and services stay listed and are unassigned. |
| `POST /v1/visual-search/identify` | customer | Identify nearby in-stock products from an uploaded image. Body `{ imageAssetId, lat, lng, radiusMeters? }`. Gemini classifies the photo into a platform category, then matches live nearby shop products (exact name first, related labels to fill). Sponsored shops rank first. Response `{ matches: [{ productId, vendorId, name, confidence, imageUrl?, isSponsored }], providerAvailable, message }`. Returns empty matches with `providerAvailable: false` when `GEMINI_API_KEY` is unset. |
| `GET /v1/master-products` | public | List master catalogue items. Query: `categorySlug`, `q`, `kind` (`product` \| `dish` \| `service`). Response `{ filters, data }` with `sku`, `section`, `quantityLabel`, `isVeg`, `suggestedMrpMinor`, `imageUrl`. |
| `GET /v1/master-products/search?q=` | public | Name/brand search. Optional `categorySlug` scopes onboarding search to the vendor's department. |
| `POST /v1/vendors/{vendorId}/products` | vendor member | Add a product/manual listing or attach a master product. |
| `PATCH /v1/vendors/{vendorId}/products/{productId}` | vendor member | Update product, price, stock state, images, or discount. |
| `POST /v1/vendors/me/services` | vendor member | Create a service offering (`name`, `priceMinor`, `imageUrl?`, `sectionName?`, `masterProductId?`). Custom adds set `needsReview: true`; master picks do not. |
| `PATCH /v1/vendors/me/services/{serviceId}` | vendor member | Update a vendor service. |
| `GET /v1/products/{productId}` | public/customer | Product detail. Optional `lat`, `lng`, `radiusMeters`. `priceHistory` and `nearbySellers` are returned only for Premium customers; other callers get empty arrays. Nearby same-SKU prices use the Premium radius when coordinates are sent. |
| `POST /v1/products/{productId}/restock-requests` | customer | Register a restock interest. |
| `GET /v1/admin/categories` | admin | List platform categories, ordered by name. Includes `icon`, `imageUrl`, `isActive`. |
| `POST /v1/admin/categories` | admin | Create a category. Body `{ name, vendorKind?: "SHOP" \| "SERVICE_PROVIDER", slug?, icon?, imageUrl? }`. Slug is generated from name when omitted. |
| `PATCH /v1/admin/categories/{categoryId}` | admin | Update a category. Body `{ name?, vendorKind?, icon?, imageUrl?, isActive? }`. At least one field required. Replacing `imageUrl` deletes the previous unused `/v1/media/...` asset. |
| `DELETE /v1/admin/categories/{categoryId}` | admin | Delete a category and its master products. 409 if vendors or listings still use it. |
| `GET /v1/admin/master-products` | admin | List master catalogue items (including inactive), ordered by name. Query: `categorySlug`, `search`, `limit`, `offset`. Response includes `suggestedMrpMinor`, `quantityLabel`, `isVeg`, `description`, `imageUrl`. |
| `POST /v1/admin/master-products` | admin | Create a master catalogue item. Body `{ name, categorySlug, brand?, section?, kind?, suggestedMrpMinor?, quantityLabel?, isVeg?, description?, imageUrl?, isActive? }`. |
| `PATCH /v1/admin/master-products/{productId}` | admin | Update a master catalogue item. Same optional fields as create, plus `name` and `categorySlug`. At least one field required. Replacing `imageUrl` deletes the previous unused `/v1/media/...` asset. |
| `DELETE /v1/admin/master-products/{productId}` | admin | Remove a master catalogue item. Vendor listings stay published. |
| `GET /v1/admin/custom-listings` | admin | List live vendor products or services with `needsReview=true`. Query: `kind` (`product` \| `service`), `limit`, `offset`. |
| `POST /v1/admin/custom-listings/{listingId}/review` | admin | Body `{ action: "clear" \| "add_to_master", kind }`. Clears the review flag. `add_to_master` upserts `master_products`. Never unpublishes the vendor item. |
| `POST /v1/master-product-requests` | vendor | Legacy request to expand the global master list. Not used by onboarding. Body `{ name, description, mrpMinor, imageUrl?, categorySlug? }`. |
| `GET /v1/admin/master-product-requests` | admin | List vendor product-add requests. Query: `status` (`PENDING` \| `APPROVED` \| `REJECTED`), `limit`, `offset`. |
| `POST /v1/admin/master-product-requests/{requestId}/review` | admin | Approve (creates a master product) or reject. Body `{ status: "APPROVED" \| "REJECTED", adminNotes? }`. |

`POST /v1/vendors/me/products` (and `{vendorId}/products`) accepts `name`, `description`, `priceMinor`, `mrpMinor`, `masterProductId`, `sectionName`, `imageUrl`, `isVeg`, `quantityLabel`, `requiresPreparation`, and availability. When omitted, `requiresPreparation` defaults from the vendor's platform category (food categories default to `true`; retail defaults to `false`). `PATCH` also accepts `sectionName` to move or unassign an item. Product responses include `requiresPreparation`. Master picks copy name/image from `master_products` and set `needsReview: false`. Custom adds go live immediately with `needsReview: true`. Customer catalogue endpoints ignore the flag. The API validates that an item price is non-negative and that a vendor can only reference its own uploaded media.

Saved delivery partners for vendor self-delivery: `GET /v1/vendors/me/delivery-contacts`, `POST /v1/vendors/me/delivery-contacts` (`{ name, phone }`), `PATCH /v1/vendors/me/delivery-contacts/{contactId}` (`{ name, phone }`), `DELETE /v1/vendors/me/delivery-contacts/{contactId}`. Assigning a rider via `PATCH /v1/vendors/me/orders/{orderId}/rider` upserts the partner for reuse.

Order list/detail responses expose `needsPreparation`: `true` when **any** order line snapshot has `requiresPreparation: true` (mixed carts use the preparation flow if one item needs it).

### Cart, order, and fulfillment

| Method and path | Auth | Purpose |
|---|---|---|
| `GET /v1/cart` / `PUT /v1/cart` | customer | Read merged active carts (one ACTIVE cart per shop). PUT replaces one shop's items and leaves other shops untouched. Checkout remains one vendor per order. |
| `POST /v1/orders` | customer | Create order/request from cart with fulfilment and payment choice. Idempotency required. |
| `GET /v1/orders/{orderId}` | participant/admin | Read order, item, payment, fulfillment, and timeline state. |
| `GET /v1/orders` | authenticated | Customer/vendor/delivery scoped order list. |
| `POST /v1/orders/{orderId}/accept` | vendor member | Accept a request; unlock direct-UPI payment if applicable. Optional body `{ deliveryFeeMinor?: number }` overrides the onboarding default for this order (vendor delivery only). Backend recalculates the total. Response includes `distance` / `distanceMeters` from shop to customer. |
| `POST /v1/orders/{orderId}/cancel` | customer | Cancel while `PENDING_VENDOR_ACCEPTANCE` or `CONFIRMED`. Body `{ reason?: string }`. `409` otherwise. |
| `POST /v1/orders/{orderId}/reject` | vendor member | Reject with reason; starts platform-flow refund if captured. |
| `POST /v1/orders/{orderId}/status` | authorized participant | Valid state transition, e.g. packing/dispatch/delivered. |
| `POST /v1/orders/{orderId}/payment-confirmations` | customer/vendor | Record direct-UPI customer paid or vendor received confirmation. |
| `POST /v1/orders/{orderId}/disputes` | customer/vendor/admin | Create/resolve P2P dispute with evidence/reference. |
| `POST /v1/orders/{orderId}/delivery-assignment` | admin/dispatcher | Assign a delivery partner for internal fulfillment. This is not a customer checkout option. |

Order creation response includes immutable price breakdown, selected fulfillment, payment flow/status, status, expiry time where relevant, and an `actions` list. For direct UPI the QR/UPI payment instruction is absent until acceptance. State transition requests include `toStatus`, optional `reason`, and source metadata; invalid transitions return `409 Conflict`.

Customer checkout fulfillment is `VENDOR_DELIVERY` or `SELF_PICKUP` only.

### Payments, offers, wallets, and ads

| Method and path | Auth | Purpose |
|---|---|---|
| `POST /v1/payments/razorpay/orders` | customer | Create provider order for eligible platform-controlled order. Body `{ orderId }`. |
| `POST /v1/payments/razorpay/verify` | customer | Confirm Razorpay payment; sets `paymentStatus` to `CAPTURED` without changing `orderStatus`. |
| `POST /v1/payments/direct-upi/instructions` | customer | Get vendor UPI/QR only after accepted eligible request. |
| `POST /v1/orders/{orderId}/refunds` | admin/service | Initiate Razorpay refund; records ledger event. |
| `POST /v1/coupons/validate` | customer | Validate coupon against cart/payment flow. |
| `GET /v1/vendors/me/coupons` | vendor | List this vendor's coupons. |
| `POST /v1/vendors/me/coupons` | vendor | Create a vendor-funded coupon. |
| `PATCH /v1/vendors/me/coupons/{couponId}` | vendor | Set `{ isActive }`. Inactive codes cannot be applied at checkout. |
| `DELETE /v1/vendors/me/coupons/{couponId}` | vendor | Delete an unused coupon. `409` if it has redemptions — inactivate instead. |
| `GET /v1/me/wallet` | customer | Customer prepaid wallet balance and ledger history. |
| `POST /v1/me/wallet/top-ups` | customer | Create Razorpay order to top up the customer wallet. |
| `POST /v1/me/wallet/top-ups/verify` | customer | Confirm a wallet top-up after Razorpay checkout. |
| `GET /v1/me/subscription` | customer | Current Premium plan and subscription status. |
| `POST /v1/me/subscriptions` | customer | Start Razorpay Premium subscription checkout. Returns `{ subscriptionId, razorpaySubscriptionId, keyId, amountMinor, currency, alreadyActive }`. |
| `POST /v1/me/subscriptions/verify` | customer | Confirm Premium after Razorpay checkout. Body `{ razorpaySubscriptionId, razorpayPaymentId, razorpaySignature }`. Activates the plan without waiting for the webhook. |
| `POST /v1/me/subscriptions/pay-with-wallet` | customer | Pay one month of Premium from the customer wallet. No body; amount is the server plan price. Debits the wallet, activates Premium for one month, and returns the same payload as `GET /v1/me/subscription`. Insufficient balance → `422` (`INSUFFICIENT_WALLET`). Already active → `409`. Honor `Idempotency-Key` so a retry does not debit twice. |
| `POST /v1/me/subscriptions/cancel` | customer | Cancel the current Premium subscription. Wallet-paid months are not refunded. |
| `POST /v1/ads/campaigns` | vendor member | Create a campaign. Body includes `name`, `adType` (`SPONSORED_VENDOR` \| `SPONSORED_PRODUCT` \| `CATEGORY_BOOST` \| `JOB_BOOST`), `budgetMinor`, `bidAmountMinor`, `startsAt`, optional `productId` / `categoryId` / `jobId` / `dailyBudgetMinor` / `endsAt` / `submit` / `title` / `imageUrl`. `CATEGORY_BOOST` requires `categoryId`. `JOB_BOOST` requires an owned, active, unexpired `jobId`. Omit `imageUrl` to snapshot the shop banner (`coverImageUrl`), product photo, or job title + shop cover. Pass `imageUrl` for a custom poster (`http(s)` or `/v1/media/...`). `submit: false` stores `DRAFT`; `submit: true` (default) stores `PENDING` until an admin approves it. Campaigns do not go `ACTIVE` on create. |
| `GET /v1/ads/campaigns` | vendor member | List the vendor's campaigns. |
| `GET /v1/ads/campaigns/{id}` | vendor member | Campaign detail and metrics. |
| `PATCH /v1/ads/campaigns/{id}` | vendor member | Update budget/schedule/creative fields. |
| `POST /v1/ads/campaigns/{id}/pause` | vendor member | Pause an `ACTIVE` campaign. |
| `POST /v1/ads/campaigns/{id}/resume` | vendor member | Resume a `PAUSED` campaign. |
| `GET /v1/ads/campaigns/{id}/analytics` | vendor member | Impression/click/spend metrics. |
| `GET /v1/admin/ad-campaigns` | admin | Review queue. Query: `status` (`DRAFT` \| `PENDING` \| `ACTIVE` \| `PAUSED` \| `COMPLETED` \| `REJECTED`), `vendorId`, `limit`, `offset`. |
| `GET /v1/admin/ad-campaigns/{id}` | admin | Campaign detail for moderation. |
| `POST /v1/admin/ad-campaigns/{id}/review` | admin | Body `{ action: "APPROVE" \| "REJECT", reason? }`. Only `PENDING` campaigns can be reviewed. Approve → `ACTIVE` (schedule still gates serving). Reject → `REJECTED` and ads `INACTIVE`. |
| `GET /v1/ads/wallet` | vendor member | Ad Wallet (`ownerType=VENDOR`, `walletType=AD`) balance and recent ledger. Response: `{ walletId, balanceMinor, currency, transactions: [{ id, type: CREDIT\|DEBIT\|..., amountMinor, description, createdAt }] }`. Campaign create does not hold/debit this balance. |
| `GET /v1/ads/wallet/transactions` | vendor member | Paginated Ad Wallet ledger (`data` array, same transaction shape as `/v1/me/wallet`). Query: `limit`. |
| `POST /v1/ads/wallet/top-ups` | vendor member | Razorpay top-up, same body as customer wallet: `{ amountMinor }` (₹100–₹5,000). Response: `{ razorpayOrderId, amountMinor, currency, keyId, captured }`. Local/test auto-captures when Razorpay is unset. |
| `POST /v1/ads/wallet/top-ups/verify` | vendor member | Confirm top-up after checkout. Body: `{ razorpayOrderId, razorpayPaymentId, razorpaySignature }`. Returns the updated wallet payload. |

Placements run a second-price CPC (GSP) auction among eligible `ACTIVE` ads that can cover one bid from the Ad Wallet and remaining budget:

- Rank: `visibility_score = 0.4 * bidNorm + 0.35 * proximityNorm + 0.25 * ratingNorm` (`bidNorm` = bid / max bid in the pool; `proximityNorm` = `max(0, 1 - distanceMeters / 10000)` when lat/lng are present, else `0.5`; `ratingNorm` = `ratingAverage / 5`). Caps: home 3, search 2, category 3, jobs 3. At most one ad per vendor per response.
- Clearing price: `min(winner.bid, second.bid + 1 paise)`. A sole winner pays the ₹1 (100 paise) reserve, still capped at their max CPC. Never charge more than the winner's bid.
- `POST /v1/ads/{id}/impression` re-runs that placement auction, stores `clearing_price_minor` on the impression, and 30-minute-dedupes. Optional query: `placement` (`home` \| `search` \| `category` \| `jobs`), `categoryId`, `lat`, `lng`, `query`.
- `POST /v1/ads/{id}/click` debits the stored clearing price (or recomputes GSP). Daily spend sums those actual charges, not `clicks * currentBid`. Insufficient wallet → `422`; the ad is skipped at auction until the wallet covers one bid. Campaign `budgetMinor` is a spend cap, not an upfront hold.

| Method and path | Auth | Purpose |
|---|---|---|
| `GET /v1/ads/placements/home` | public | Auction among `SPONSORED_VENDOR` shop campaigns. Query: `lat`, `lng`, `limit`. |
| `GET /v1/ads/placements/search` | public | Auction among shop + product campaigns. Query: `query`, `lat`, `lng`, `limit`. |
| `GET /v1/ads/placements/category` | public | Auction among `CATEGORY_BOOST` ads for one category. Query: `categoryId` or `category` (slug), `lat`, `lng`, `limit`. |
| `GET /v1/ads/placements/jobs` | public | Auction among `JOB_BOOST` ads. `GET /v1/jobs` pins those winners first with `isBoosted` / `isSponsored` / `adId`. Job boost is derived at serve time; `jobs.is_boosted` is not the source of truth. |

| `POST /v1/admin/settlements/run` | admin/service | Create idempotent approved payout batch. |

Provider callbacks are not client APIs:

| Method and path | Caller | Requirement |
|---|---|---|
| `POST /v1/webhooks/razorpay` | Razorpay | Verify raw-body signature and deduplicate event ID. |
| `POST /v1/webhooks/whatsapp` | Meta/WhatsApp | Verify handshake/signature; process interactive vendor action idempotently. |
| `POST /v1/webhooks/billing-baba` | Billing Baba | Verify partner authentication and inventory event identity. |

### Billing Baba vendor integration (JWT, owner on mutate)

| Method and path | Auth | Purpose |
|---|---|---|
| `POST /v1/vendors/me/integrations/billing-baba/credentials/rotate` | vendor owner | NW-INT-012. Idempotent body `{ schema_version: 1, idempotency_key }`. Returns `partner_secret` once plus `grace_expires_at`; replay omits secret. Disabled when `BILLING_BABA_VENDOR_ROTATE_ENABLED` is off (`403` `BILLING_BABA_VENDOR_ROTATE_DISABLED`). |
| `POST /v1/vendors/me/integrations/billing-baba/partner/ping` | vendor owner | Server tests NW→BB Partner-HMAC using the stored **outbound** secret. Body `{ schema_version: 1 }`. Success `{ schema_version: 1, ok: true }`. Vendor-safe error codes: `BILLING_BABA_PEER_UNREACHABLE` (503), `BILLING_BABA_PEER_NOT_READY` (503, BB returned 404), `BILLING_BABA_PEER_CREDENTIALS_REJECTED` (401). |

### Jobs, services, bookings, trust, and admin

| Method and path | Auth | Purpose |
|---|---|---|
| `GET/POST /v1/jobs` | public/customer; vendor | Search geo-scoped jobs or create under-₹20k vacancy. |
| `POST /v1/jobs/{jobId}/applications` | customer | Apply or request WhatsApp contact. |
| `GET/POST /v1/services` | public/customer; vendor | Discover/create service offerings. |
| `POST /v1/service-bookings` | customer | Request a slot/booking. |
| `POST /v1/table-bookings` | customer | Create dining reservation. |
| `POST /v1/reports` | customer | Report a vendor or product: body `{ vendorId?, productId?, orderId?, reason, details? }`. Requires `vendorId` or `productId`. |
| `POST /v1/reports` | vendor | Report a customer: body `{ reportedUserId?, orderId?, reason, details? }`. Requires a prior conversation or an order with that customer; `orderId` alone resolves the customer. Sets `vendor_id` to the reporting shop. |
| `POST /v1/orders/{orderId}/reviews` | customer | One verified post-completion rating/review. |
| `POST /v1/media/upload-intents` | authenticated | Obtain scoped object storage upload intent. |
| `DELETE /v1/media/{assetId}` | owner or admin | Delete an unused uploaded media asset. `409` if another catalogue row still references it. Seed `/static/master-catalog/` files are never deleted. |
| `POST /v1/vendors/me/media/enhance` | authenticated | Enhance an owned uploaded photo via Gemini. Allowed during onboarding before a vendor row exists. Body `{ assetId, kind?: "product" \| "dish" \| "service" }`. `dish` uses the food thumbnail prompt. Returns a new media asset `{ id, url, mimeType, ... }` (`url` is `/v1/media/{id}/content`). Original is kept. 422 if `GEMINI_API_KEY` is unset or Gemini returns no image. |
| `POST /v1/admin/vendors/{vendorId}/verification` | admin | Approve/reject verification with audit record. |
| `GET /v1/admin/reports` | admin | Moderation queue. |

| `GET /v1/events` | public | List published local events. |
| `GET /v1/events/{eventId}` | public | Event detail, including `ticketPriceMinor`. |
| `POST /v1/events/{eventId}/tickets` | customer | Buy tickets. Body `{ quantity?: 1-10 }`. Creates **one ticket row per attendee** (each `quantity` is 1) sharing `purchaseId`. Response `{ tickets[], ticket, purchaseId, quantity, razorpayOrderId, amountMinor, currency, keyId, captured }`. Each ticket includes `ticketCode`, `qrPayload` (`nw1.{ticketId}.{ticketCode}.{hmac}`), `status` (`PENDING`\|`CONFIRMED`\|`CANCELLED`\|`USED`\|`REFUNDED`). Local/test auto-captures when Razorpay is unset. |
| `POST /v1/me/tickets/verify` | customer | Confirm Razorpay payment for a ticket order. Body `{ razorpayOrderId, razorpayPaymentId, razorpaySignature }`. Confirms every ticket on that provider order. This is **not** gate scan. |
| `GET /v1/me/tickets` | customer | List the caller's tickets. |
| `GET /v1/me/tickets/{ticketId}` | customer | Ticket detail including `qrPayload` for on-device QR rendering. |
| `POST /v1/me/tickets/{ticketId}/cancel` | customer | Unpaid/`PENDING` → `CANCELLED`. Paid/`CONFIRMED` → Razorpay refund then `REFUNDED`. |
| `POST /v1/tickets/scan` | vendor | Gate scan. Body `{ payload }` with the signed `qrPayload`. Marks `CONFIRMED` → `USED`. Invalid HMAC 400; already used 409. |
| `POST /v1/me/devices` | customer/vendor | Register the current **FCM** token `{ fcmToken, platform: ios\|android\|web }`. Local install tokens (`local-…`) are rejected by the sender. |
| `DELETE /v1/me/devices` | customer/vendor | Deactivate a token. Body `{ fcmToken }`. |
| `GET /v1/notifications` | customer/vendor | In-app notification inbox. Creating a notification also attempts FCM HTTP v1 when `FCM_*` env is set. |
| `POST /v1/notifications/{notificationId}/read` | customer/vendor | Mark one inbox notification read. |
| `POST /v1/notifications/read-all` | customer/vendor | Mark every unread inbox notification read for the caller. |
| `DELETE /v1/notifications` | customer/vendor | Remove every inbox notification for the caller (clear inbox). |
| `GET /v1/conversations` | customer/vendor | In-app SSE chat is the primary messaging channel; WhatsApp is for jobs/order ops. `POST .../messages` accepts `{ body?, mediaAssetId? }` (at least one required). Chat photos use the existing media upload intent, then `mediaAssetId`. |
| `GET /v1/vendors/me/events` | vendor | Open-app order sync. SSE events `order.created` and `order.updated` with `{ type, vendorId, orderId, orderStatus, paymentStatus }`. Fetch `GET /v1/vendors/me/orders/{orderId}` to patch lists. FCM/WhatsApp remain the background/ops channels. |

## Error, retry, and compatibility rules

Use `400` for syntactically valid but invalid input, `401` for missing/invalid token, `403` for disallowed actor, `404` for inaccessible/missing resource, `409` for stale state/idempotency conflict, `422` for business-rule rejection, `429` for rate limits, and `5xx` for server/integration faults. Clients may retry safe GETs and idempotent mutations after network failure; they must not retry a payment creation under a new idempotency key. Breaking changes require `/v2` or an announced compatibility window.
