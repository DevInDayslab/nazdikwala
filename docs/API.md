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
| `GET /v1/discovery` | customer | Nearby search. Query: `lat`, `lng`, `radiusMeters`, `query`, `category`, `openNow`, `lateNight`, `minRating`, pagination. Enforces sponsored/result caps. |
| `GET /v1/vendors/{vendorId}` | public/customer | Public storefront and trust metrics. |
| `GET /v1/vendors/by-code/{nazdikwalaId}` | public/customer | Resolve unique printed ID/QR payload. |
| `POST /v1/vendors` | vendor/admin | Create vendor organization/onboarding application. |
| `PATCH /v1/vendors/{vendorId}` | vendor owner/admin | Update profile, address, service area, hours, fulfillment configuration. |
| `PATCH /v1/vendors/{vendorId}/status` | vendor member | Set `open`, `closed`, or `busy` and late-night availability. |
| `GET /v1/vendors/{vendorId}/products` | public/customer | Visible catalogue with availability and price. |
| `POST /v1/vendors/{vendorId}/products` | vendor member | Add a product/manual listing or attach a master product. |
| `PATCH /v1/vendors/{vendorId}/products/{productId}` | vendor member | Update product, price, stock state, images, or discount. |
| `POST /v1/vendors/{vendorId}/catalogue-syncs/billing-baba` | vendor/admin | Create or run an authorized Billing Baba sync. |
| `POST /v1/products/{productId}/restock-requests` | customer | Register a restock interest. |

`POST /v1/vendors/{vendorId}/products` accepts fields such as `title`, `description`, `priceMinor`, `mrpMinor`, `masterProductId`, `categoryId`, `available`, `mediaIds`, and inventory policy. The API validates that an item price is non-negative and that a vendor can only reference its own uploaded media.

### Cart, order, and fulfillment

| Method and path | Auth | Purpose |
|---|---|---|
| `GET /v1/cart` / `PUT /v1/cart` | customer | Read/replace customer single-vendor cart. |
| `POST /v1/orders` | customer | Create order/request from cart with fulfilment and payment choice. Idempotency required. |
| `GET /v1/orders/{orderId}` | participant/admin | Read order, item, payment, fulfillment, and timeline state. |
| `GET /v1/orders` | authenticated | Customer/vendor/delivery scoped order list. |
| `POST /v1/orders/{orderId}/accept` | vendor member | Accept a request; unlock direct-UPI payment if applicable. |
| `POST /v1/orders/{orderId}/reject` | vendor member | Reject with reason; starts platform-flow refund if captured. |
| `POST /v1/orders/{orderId}/status` | authorized participant | Valid state transition, e.g. packing/dispatch/delivered. |
| `POST /v1/orders/{orderId}/payment-confirmations` | customer/vendor | Record direct-UPI customer paid or vendor received confirmation. |
| `POST /v1/orders/{orderId}/disputes` | customer/vendor/admin | Create/resolve P2P dispute with evidence/reference. |
| `POST /v1/orders/{orderId}/delivery-assignment` | admin/dispatcher | Assign platform delivery partner. |

Order creation response includes immutable price breakdown, selected fulfillment, payment flow/status, status, expiry time where relevant, and an `actions` list. For direct UPI the QR/UPI payment instruction is absent until acceptance. State transition requests include `toStatus`, optional `reason`, and source metadata; invalid transitions return `409 Conflict`.

### Payments, offers, wallets, and ads

| Method and path | Auth | Purpose |
|---|---|---|
| `POST /v1/payments/razorpay/orders` | customer | Create provider order for eligible platform-controlled order. |
| `POST /v1/payments/direct-upi/instructions` | customer | Get vendor UPI/QR only after accepted eligible request. |
| `POST /v1/orders/{orderId}/refunds` | admin/service | Initiate Razorpay refund; records ledger event. |
| `POST /v1/coupons/validate` | customer | Validate coupon against cart/payment flow. |
| `POST /v1/vendor-wallet/top-ups` | vendor member | Initiate prepaid Ad Wallet top-up. |
| `GET /v1/vendor-wallet` | vendor member | Wallet balance and transaction history. |
| `POST /v1/ad-campaigns` | vendor member/admin | Create sponsored/category/banner/job campaign from wallet. |
| `GET /v1/ad-campaigns` | vendor/admin | Campaign status and plain-language metrics. |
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
| `POST /v1/admin/vendors/{vendorId}/verification` | admin | Approve/reject verification with audit record. |
| `GET /v1/admin/reports` | admin | Moderation queue. |

## Error, retry, and compatibility rules

Use `400` for syntactically valid but invalid input, `401` for missing/invalid token, `403` for disallowed actor, `404` for inaccessible/missing resource, `409` for stale state/idempotency conflict, `422` for business-rule rejection, `429` for rate limits, and `5xx` for server/integration faults. Clients may retry safe GETs and idempotent mutations after network failure; they must not retry a payment creation under a new idempotency key. Breaking changes require `/v2` or an announced compatibility window.
