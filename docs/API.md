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
| `GET /v1/me` | Return current profile and entitlements |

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
| `GET /v1/discovery` | customer | Nearby search. Query: `lat`, `lng`, `radiusMeters`, `query`, `category`, `openNow`, `lateNight`, `minRating`, `surface` (`home` \| `search`), pagination. Enforces sponsored/result caps. Home/browse: Premium users receive expanded radius and uncapped organic results. Search (`surface=search`): hard 5 km locality radius for everyone; free users receive the 10 nearest shops (`total` is the in-radius count, no `nextCursor`); Premium users receive all in-radius shops. |
| `GET /v1/discovery/trending` | public/customer | Nearby trending queries derived from live catalog and categories. |
| `GET /v1/vendors/{vendorId}` | public/customer | Public storefront and trust metrics. |
| `GET /v1/vendors/by-code/{nazdikwalaId}` | public/customer | Resolve unique printed ID/QR payload. |
| `POST /v1/vendors` | vendor/admin | Create vendor organization/onboarding application. |
| `PATCH /v1/vendors/{vendorId}` | vendor owner/admin | Update profile, address, service area, hours, fulfillment configuration. |
| `PATCH /v1/vendors/{vendorId}/status` | vendor member | Set `open`, `closed`, or `busy` and late-night availability. |
| `GET /v1/vendors/{vendorId}/products` | public/customer | Visible catalogue with availability and price. |
| `POST /v1/visual-search/identify` | customer | Identify nearby in-stock products from an uploaded image. Body `{ imageAssetId, lat, lng, radiusMeters? }`. Response `{ matches, providerAvailable, message }`. Returns empty matches with `providerAvailable: false` when `VISUAL_SEARCH_API_URL` or `VISUAL_SEARCH_API_KEY` is unset. |
| `POST /v1/vendors/{vendorId}/products` | vendor member | Add a product/manual listing or attach a master product. |
| `PATCH /v1/vendors/{vendorId}/products/{productId}` | vendor member | Update product, price, stock state, images, or discount. |
| `POST /v1/vendors/{vendorId}/catalogue-syncs/billing-baba` | vendor/admin | Create or run an authorized Billing Baba sync. |
| `POST /v1/products/{productId}/restock-requests` | customer | Register a restock interest. |
| `POST /v1/master-product-requests` | vendor | Request a missing master-catalogue product. Body `{ name, description, mrpMinor, imageUrl?, categorySlug? }`. Image is optional. Allowed during onboarding before a vendor profile exists. |
| `GET /v1/admin/master-product-requests` | admin | List vendor product-add requests. Query: `status` (`PENDING` \| `APPROVED` \| `REJECTED`), `limit`, `offset`. |
| `POST /v1/admin/master-product-requests/{requestId}/review` | admin | Approve (creates a master product) or reject. Body `{ status: "APPROVED" \| "REJECTED", adminNotes? }`. |

`POST /v1/vendors/{vendorId}/products` accepts fields such as `title`, `description`, `priceMinor`, `mrpMinor`, `masterProductId`, `categoryId`, `available`, `mediaIds`, and inventory policy. The API validates that an item price is non-negative and that a vendor can only reference its own uploaded media.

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
| `GET /v1/me/wallet` | customer | Customer prepaid wallet balance and ledger history. |
| `POST /v1/me/wallet/top-ups` | customer | Create Razorpay order to top up the customer wallet. |
| `POST /v1/me/wallet/top-ups/verify` | customer | Confirm a wallet top-up after Razorpay checkout. |
| `GET /v1/me/subscription` | customer | Current Premium plan and subscription status. |
| `POST /v1/me/subscriptions` | customer | Start Razorpay Premium subscription checkout. Returns `{ subscriptionId, razorpaySubscriptionId, keyId, amountMinor, currency, alreadyActive }`. |
| `POST /v1/me/subscriptions/verify` | customer | Confirm Premium after Razorpay checkout. Body `{ razorpaySubscriptionId, razorpayPaymentId, razorpaySignature }`. Activates the plan without waiting for the webhook. |
| `POST /v1/me/subscriptions/pay-with-wallet` | customer | Pay one month of Premium from the customer wallet. No body; amount is the server plan price. Debits the wallet, activates Premium for one month, and returns the same payload as `GET /v1/me/subscription`. Insufficient balance → `422` (`INSUFFICIENT_WALLET`). Already active → `409`. Honor `Idempotency-Key` so a retry does not debit twice. |
| `POST /v1/me/subscriptions/cancel` | customer | Cancel the current Premium subscription. Wallet-paid months are not refunded. |
| `POST /v1/ads/campaigns` | vendor member | Create a sponsored vendor/product campaign. Body includes `name`, `adType` (`SPONSORED_VENDOR` \| `SPONSORED_PRODUCT`), `budgetMinor`, `bidAmountMinor`, `startsAt`, optional `productId` / `dailyBudgetMinor` / `endsAt` / `submit`. |
| `GET /v1/ads/campaigns` | vendor member | List the vendor's campaigns. |
| `GET /v1/ads/campaigns/{id}` | vendor member | Campaign detail and metrics. |
| `PATCH /v1/ads/campaigns/{id}` | vendor member | Update budget/schedule/creative fields. |
| `POST /v1/ads/campaigns/{id}/pause` | vendor member | Pause an active campaign. |
| `POST /v1/ads/campaigns/{id}/resume` | vendor member | Resume a paused campaign. |
| `GET /v1/ads/campaigns/{id}/analytics` | vendor member | Impression/click/spend metrics. |
| `GET /v1/ads/wallet` | vendor member | Ad Wallet (`ownerType=VENDOR`, `walletType=AD`) balance and recent ledger. Response: `{ walletId, balanceMinor, currency, transactions: [{ id, type: CREDIT\|DEBIT\|..., amountMinor, description, createdAt }] }`. Campaign create does not hold/debit this balance. |
| `GET /v1/ads/wallet/transactions` | vendor member | Paginated Ad Wallet ledger (`data` array, same transaction shape as `/v1/me/wallet`). Query: `limit`. |
| `POST /v1/ads/wallet/top-ups` | vendor member | Razorpay top-up, same body as customer wallet: `{ amountMinor }` (₹100–₹5,000). Response: `{ razorpayOrderId, amountMinor, currency, keyId, captured }`. Local/test auto-captures when Razorpay is unset. |
| `POST /v1/ads/wallet/top-ups/verify` | vendor member | Confirm top-up after checkout. Body: `{ razorpayOrderId, razorpayPaymentId, razorpaySignature }`. Returns the updated wallet payload. |

Clicks are pay-per-click: `POST /v1/ads/{id}/click` debits `bidAmountMinor` from the vendor Ad Wallet in the same transaction as campaign spend. Insufficient balance → `422` (`Ad wallet balance insufficient`); the ad is not served in placements until the wallet covers one bid. Campaign `budgetMinor` is still a spend cap, not an upfront hold.

| `POST /v1/admin/settlements/run` | admin/service | Create idempotent approved payout batch. |

Provider callbacks are not client APIs:

| Method and path | Caller | Requirement |
|---|---|---|
| `POST /v1/webhooks/razorpay` | Razorpay | Verify raw-body signature and deduplicate event ID. |
| `POST /v1/webhooks/whatsapp` | Meta/WhatsApp | Verify handshake/signature; process interactive vendor action idempotently. |
| `POST /v1/webhooks/billing-baba` | Billing Baba | Verify partner authentication and inventory event identity. |

### Jobs, services, bookings, trust, and admin

| Method and path | Auth | Purpose |
|---|---|---|
| `GET/POST /v1/jobs` | public/customer; vendor | Search geo-scoped jobs or create under-₹20k vacancy. |
| `POST /v1/jobs/{jobId}/applications` | customer | Apply or request WhatsApp contact. |
| `GET/POST /v1/services` | public/customer; vendor | Discover/create service offerings. |
| `POST /v1/service-bookings` | customer | Request a slot/booking. |
| `POST /v1/table-bookings` | customer | Create dining reservation. |
| `POST /v1/vendors/{vendorId}/reports` | customer | Report `fraud`, `fake_listing`, or another standardized reason. |
| `POST /v1/orders/{orderId}/reviews` | customer | One verified post-completion rating/review. |
| `POST /v1/media/upload-intents` | authenticated | Obtain scoped object storage upload intent. |
| `POST /v1/vendors/me/media/enhance` | vendor | Enhance an uploaded product photo via Gemini 2.5 Flash Image. Body `{ assetId }`. Returns a new media asset `{ id, url, mimeType, ... }` (`url` is `/v1/media/{id}/content`). Original is kept. 422 if `GEMINI_API_KEY` is unset or Gemini returns no image. |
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
| `GET /v1/notifications` | customer | In-app notification inbox. Creating a notification also attempts FCM HTTP v1 when `FCM_*` env is set. |
| `GET /v1/conversations` | customer/vendor | In-app SSE chat is the primary messaging channel; WhatsApp is for jobs/order ops. `POST .../messages` accepts `{ body?, mediaAssetId? }` (at least one required). Chat photos use the existing media upload intent, then `mediaAssetId`. |
| `GET /v1/vendors/me/events` | vendor | Open-app order sync. SSE events `order.created` and `order.updated` with `{ type, vendorId, orderId, orderStatus, paymentStatus }`. Fetch `GET /v1/vendors/me/orders/{orderId}` to patch lists. FCM/WhatsApp remain the background/ops channels. |

## Error, retry, and compatibility rules

Use `400` for syntactically valid but invalid input, `401` for missing/invalid token, `403` for disallowed actor, `404` for inaccessible/missing resource, `409` for stale state/idempotency conflict, `422` for business-rule rejection, `429` for rate limits, and `5xx` for server/integration faults. Clients may retry safe GETs and idempotent mutations after network failure; they must not retry a payment creation under a new idempotency key. Breaking changes require `/v2` or an announced compatibility window.
