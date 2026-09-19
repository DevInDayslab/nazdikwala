# Nazdikwala Database Architecture & Schema

> Canonical database architecture for the Nazdikwala platform.
>
> **Status:** Target Architecture  
> **Database:** PostgreSQL  
> **ORM:** Drizzle ORM  
> **Backend:** Fastify + TypeScript  
> **Primary Source of Truth:** PostgreSQL

---

## Table of Contents

1. [Purpose](#1-purpose)
2. [Database Architecture](#2-database-architecture)
3. [Design Principles](#3-design-principles)
4. [Naming Conventions](#4-naming-conventions)
5. [Domain Overview](#5-domain-overview)
6. [Entity Relationship Overview](#6-entity-relationship-overview)
7. [Identity Domain](#7-identity-domain)
8. [Vendor Domain](#8-vendor-domain)
9. [Catalog Domain](#9-catalog-domain)
10. [Discovery Domain](#10-discovery-domain)
11. [Cart & Order Domain](#11-cart--order-domain)
12. [Payment Domain](#12-payment-domain)
13. [Delivery Domain](#13-delivery-domain)
14. [Financial Domain](#14-financial-domain)
15. [Coupon & Discount Domain](#15-coupon--discount-domain)
16. [Advertising Domain](#16-advertising-domain)
17. [Jobs Domain](#17-jobs-domain)
18. [Services & Booking Domain](#18-services--booking-domain)
19. [Trust & Safety Domain](#19-trust--safety-domain)
20. [Communication Domain](#20-communication-domain)
21. [Subscription Domain](#21-subscription-domain)
22. [Administration & Audit](#22-administration--audit)
23. [Order State Machines](#23-order-state-machines)
24. [Financial Invariants](#24-financial-invariants)
25. [Constraints & Indexing](#25-constraints--indexing)
26. [Geospatial Data](#26-geospatial-data)
27. [Object Storage](#27-object-storage)
28. [External Integrations](#28-external-integrations)
29. [Future AI Data](#29-future-ai-data)
30. [Migration Strategy](#30-migration-strategy)
31. [Seed Data](#31-seed-data)
32. [Implementation Order](#32-implementation-order)
33. [Out of Scope](#33-out-of-scope)
34. [Schema Status](#34-schema-status)

---

# 1. Purpose

This document defines the canonical PostgreSQL database architecture for Nazdikwala.

PostgreSQL is the source of truth for persistent business state across:

- Customer mobile application
- Vendor mobile application
- Vendor web dashboard
- Admin panel
- Fastify API
- Payment systems
- Delivery operations
- Financial operations
- Advertising
- Jobs
- Bookings
- Notifications
- External integrations

The database is designed around the principle that different applications are clients of the same business domain.

A feature should therefore create **one authoritative business entity** rather than separate entities for each client application.

---

# 2. Database Architecture

Nazdikwala uses a single PostgreSQL database behind a single Fastify API.

```mermaid
flowchart LR
    Customer["Customer App<br/>Flutter"]
    VendorApp["Vendor App<br/>Flutter"]
    VendorWeb["Vendor Web<br/>Next.js"]
    Admin["Admin Panel<br/>Next.js"]
    API["Fastify API"]
    DB[("PostgreSQL")]
    ORM["Drizzle ORM"]
    Storage["Object Storage"]
    Razorpay["Razorpay"]
    WhatsApp["WhatsApp Business API"]
    FCM["Firebase Cloud Messaging"]
    Billing["Billing Baba"]

    Customer --> API
    VendorApp --> API
    VendorWeb --> API
    Admin --> API

    API --> ORM
    ORM --> DB

    API --> Storage
    API --> Razorpay
    API --> WhatsApp
    API --> FCM
    API --> Billing
```

## Core Stack

| Layer | Technology |
|---|---|
| Database | PostgreSQL |
| ORM | Drizzle ORM |
| Database driver | PostgreSQL driver |
| Backend | Fastify |
| Language | TypeScript |
| Object storage | Railway Object Storage |
| Payments | Razorpay |
| Messaging | WhatsApp Business API |
| Push notifications | Firebase Cloud Messaging |

---

# 3. Design Principles

## 3.1 PostgreSQL Is the Source of Truth

Persistent business state must live in PostgreSQL.

External services are integrations, not sources of truth.

Examples:

- Razorpay is not the source of truth for an order.
- Firebase is not the source of truth for users.
- WhatsApp is not the source of truth for conversations/events.
- Object storage is not the source of truth for media ownership.

---

## 3.2 UUID Primary Keys

Internal entities use UUID primary keys.

Example:

```text
users.id
vendors.id
orders.id
products.id
payments.id
```

Business-facing identifiers should be separate.

Example:

```text
orders.id            -> internal UUID
orders.order_number  -> customer-facing order number

vendors.id            -> internal UUID
vendors.nazdikwala_id -> public vendor identifier
```

Internal database IDs should not unnecessarily become public API identifiers.

---

## 3.3 Money

All persisted monetary values must use PostgreSQL `numeric`.

Recommended:

```text
numeric(12,2)
```

Never persist financial values as JavaScript floating-point numbers.

Examples:

- Product price
- Order subtotal
- Tax
- Delivery fee
- Platform fee
- Discount
- Payment amount
- Refund amount
- Wallet transaction
- Settlement

---

## 3.4 Timestamps

Use timezone-aware timestamps:

```text
timestamptz
```

Major entities should contain:

```text
created_at
updated_at
```

Lifecycle-specific timestamps should be added where required:

```text
accepted_at
rejected_at
cancelled_at
delivered_at
completed_at
expired_at
```

---

## 3.5 Financial Immutability

Financial history must not be silently overwritten or deleted.

Incorrect:

```sql
UPDATE wallet_transaction
SET amount = ...
```

Correct:

```text
new adjustment transaction
```

Corrections must create additional records.

---

## 3.6 Historical Snapshots

Business records that represent historical events must preserve the values that existed at the time of the event.

For example, an order item stores:

```text
product_name_snapshot
unit_price
mrp
```

The application must never reconstruct an old order using the product's current name or price.

---

## 3.7 Explicit State Machines

Important business processes must use explicit states.

Examples:

- Order status
- Payment status
- Delivery status
- Vendor verification
- Advertisement lifecycle
- Coupon lifecycle
- Settlement lifecycle

State transitions should be validated by the backend.

---

# 4. Naming Conventions

## Tables

Use plural `snake_case`.

```text
users
vendors
vendor_members
order_items
payment_events
wallet_transactions
```

## Columns

Use `snake_case`.

```text
created_at
updated_at
vendor_id
payment_status
```

## Foreign Keys

Use:

```text
<entity>_id
```

Examples:

```text
user_id
vendor_id
order_id
product_id
```

## Boolean Columns

Use positive `is_*` or `has_*` naming.

```text
is_active
is_verified
is_available
is_default
```

---

# 5. Domain Overview

The database is divided into the following business domains.

| Domain | Tables |
|---|---|
| Identity | `users`, `user_devices`, `user_addresses` |
| Vendor | `vendors`, `vendor_members`, `vendor_payment_profiles`, `vendor_integrations` |
| Catalog | `categories`, `master_products`, `master_product_requests`, `products`, `inventory`, `product_price_history`, `media_assets` |
| Discovery | `favorites`, `restock_requests` |
| Cart & Orders | `carts`, `cart_items`, `orders`, `order_items`, `order_status_history` |
| Payments | `payments`, `payment_events`, `refunds` |
| Delivery | `delivery_partners`, `deliveries`, `delivery_status_history` |
| Finance | `wallets`, `wallet_transactions`, `ledger_entries`, `settlements` |
| Discounts | `coupons`, `coupon_redemptions` |
| Advertising | `ad_products`, `advertisements`, `ad_wallets`, `ad_wallet_transactions`, `ad_events` |
| Jobs | `jobs`, `job_applications` |
| Services | `services`, `service_bookings`, `table_bookings` |
| Trust & Safety | `reviews`, `reports` |
| Communication | `notifications`, `notification_deliveries`, `whatsapp_events` |
| Subscriptions | `subscription_plans`, `subscriptions` |
| Administration | `audit_logs` |

---

# 6. Entity Relationship Overview

```mermaid
erDiagram
    USERS ||--o{ USER_DEVICES : owns
    USERS ||--o{ USER_ADDRESSES : saves
    USERS ||--o{ FAVORITES : creates
    USERS ||--o{ ORDERS : places
    USERS ||--o{ REVIEWS : writes
    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ JOB_APPLICATIONS : submits
    USERS ||--o{ SERVICE_BOOKINGS : makes
    USERS ||--o{ TABLE_BOOKINGS : makes
    USERS ||--o{ VENDOR_MEMBERS : belongs_to

    VENDORS ||--o{ VENDOR_MEMBERS : has
    VENDORS ||--o{ PRODUCTS : owns
    VENDORS ||--o{ SERVICES : provides
    VENDORS ||--o{ ORDERS : receives
    VENDORS ||--o{ JOBS : posts
    VENDORS ||--o{ ADVERTISEMENTS : creates
    VENDORS ||--o{ REVIEWS : receives
    VENDORS ||--o{ RESTOCK_REQUESTS : receives

    CATEGORIES ||--o{ CATEGORIES : contains
    CATEGORIES ||--o{ MASTER_PRODUCTS : classifies
    CATEGORIES ||--o{ PRODUCTS : classifies
    CATEGORIES ||--o{ JOBS : classifies
    CATEGORIES ||--o{ SERVICES : classifies

    MASTER_PRODUCTS ||--o{ PRODUCTS : referenced_by

    PRODUCTS ||--o{ INVENTORY : has
    PRODUCTS ||--o{ PRODUCT_PRICE_HISTORY : tracks
    PRODUCTS ||--o{ ORDER_ITEMS : ordered_as
    PRODUCTS ||--o{ RESTOCK_REQUESTS : requested_for
    PRODUCTS ||--o{ CART_ITEMS : added_to

    CARTS ||--o{ CART_ITEMS : contains

    ORDERS ||--o{ ORDER_ITEMS : contains
    ORDERS ||--o{ ORDER_STATUS_HISTORY : tracks
    ORDERS ||--o{ PAYMENTS : has
    ORDERS ||--o{ REFUNDS : may_have
    ORDERS ||--o| DELIVERIES : fulfilled_by
    ORDERS ||--o| REVIEWS : reviewed_by
    ORDERS ||--o{ LEDGER_ENTRIES : produces

    PAYMENTS ||--o{ PAYMENT_EVENTS : generates
    PAYMENTS ||--o{ REFUNDS : refunded_by

    DELIVERY_PARTNERS ||--o{ DELIVERIES : handles
    DELIVERIES ||--o{ DELIVERY_STATUS_HISTORY : tracks

    WALLETS ||--o{ WALLET_TRANSACTIONS : contains
    WALLETS ||--o{ SETTLEMENTS : settled_through

    COUPONS ||--o{ COUPON_REDEMPTIONS : redeemed_as
    ORDERS ||--o| COUPON_REDEMPTIONS : uses

    AD_PRODUCTS ||--o{ ADVERTISEMENTS : defines
    ADVERTISEMENTS ||--o{ AD_EVENTS : generates
    AD_WALLETS ||--o{ AD_WALLET_TRANSACTIONS : contains

    JOBS ||--o{ JOB_APPLICATIONS : receives

    SERVICES ||--o{ SERVICE_BOOKINGS : booked_as

    NOTIFICATIONS ||--o{ NOTIFICATION_DELIVERIES : delivered_through

    SUBSCRIPTION_PLANS ||--o{ SUBSCRIPTIONS : contains
    USERS ||--o{ SUBSCRIPTIONS : subscribes
```

---

# 7. Identity Domain

## 7.1 `users`

Central identity record for a person using Nazdikwala.

| Field | Type | Notes |
|---|---|---|
| `id` | UUID | Primary key |
| `phone` | varchar | Unique where applicable |
| `email` | varchar | Nullable |
| `name` | varchar | Display name |
| `profile_image_asset_id` | UUID | Nullable |
| `role` | enum | `CUSTOMER`, `VENDOR`, `DELIVERY_PARTNER`, `ADMIN` |
| `is_verified` | boolean | Verification status |
| `is_active` | boolean | Account status |
| `orders_count` | integer | Cached count of placed orders |
| `created_at` | timestamptz | Required |
| `updated_at` | timestamptz | Required |

`role` is not the sole authorization mechanism. Permissions should be determined through application-level authorization and domain membership.

---

## 7.2 `user_devices`

Stores devices used for push notifications.

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `device_token` | text |
| `platform` | enum |
| `app_version` | varchar |
| `is_active` | boolean |
| `last_seen_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Relationship:

```text
users 1 ──── N user_devices
```

---

## 7.3 `user_addresses`

Saved customer addresses.

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `label` | varchar |
| `address_line` | text |
| `landmark` | varchar |
| `city` | varchar |
| `state` | varchar |
| `postal_code` | varchar |
| `latitude` | numeric |
| `longitude` | numeric |
| `is_default` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

# 8. Vendor Domain

## 8.1 `vendors`

Represents a shop, restaurant, service provider, or other local business.

| Field | Type | Notes |
|---|---|---|
| `id` | UUID | Primary key |
| `owner_user_id` | UUID | Owner |
| `name` | varchar | Business name |
| `description` | text | Nullable |
| `phone` | varchar | Business contact |
| `whatsapp_number` | varchar | Nullable |
| `unique_nazdikwala_id` | varchar | Public unique identifier |
| `qr_code_asset_id` | UUID | Nullable |
| `category_id` | UUID | Primary category |
| `verification_status` | enum | `PENDING`, `VERIFIED`, `REJECTED`, `SUSPENDED` |
| `operational_status` | enum | `OPEN`, `CLOSED`, `BUSY` |
| `is_late_night` | boolean | Supports late-night discovery |
| `rating_average` | numeric(3,2) | Cached aggregate |
| `rating_count` | integer | Cached aggregate |
| `completed_orders_count` | integer | Cached aggregate |
| `latitude` | numeric | Location |
| `longitude` | numeric | Location |
| `address` | text | Business address |
| `city` | varchar | City |
| `state` | varchar | State |
| `postal_code` | varchar | Postal code |
| `created_at` | timestamptz | Required |
| `updated_at` | timestamptz | Required |

---

## 8.2 `vendor_members`

Allows multiple users to operate a vendor account.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `user_id` | UUID |
| `role` | enum |
| `created_at` | timestamptz |

Roles:

- `OWNER`
- `MANAGER`
- `STAFF`

Unique constraint:

```text
(vendor_id, user_id)
```

---

## 8.3 `vendor_payment_profiles`

Payment configuration isolated from the public vendor profile.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `payment_flow` | enum |
| `razorpay_account_reference` | varchar |
| `upi_id` | varchar |
| `upi_qr_asset_id` | UUID |
| `is_verified` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 8.4 `vendor_integrations`

External vendor integrations.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `provider` | enum |
| `external_account_id` | varchar |
| `status` | enum |
| `configuration` | jsonb |
| `last_synced_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Initial provider:

```text
BILLING_BABA
```

Sensitive credentials must not be stored in plaintext.

---

# 9. Catalog Domain

## 9.1 `categories`

Hierarchical platform categories.

| Field | Type |
|---|---|
| `id` | UUID |
| `parent_id` | UUID nullable |
| `name` | varchar |
| `slug` | varchar unique |
| `description` | text |
| `icon` | varchar |
| `is_active` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 9.2 `master_products`

Global product / dish / service catalogue. Seeded from JSON files; insert-if-missing by `sku`. Admin writes win on later seeds.

Examples:

- Maggi
- Amul Milk
- OTC pharmacy items

| Field | Type |
|---|---|
| `id` | UUID |
| `sku` | varchar unique |
| `name` | varchar |
| `brand` | varchar |
| `category_slug` | varchar |
| `section` | varchar |
| `quantity_label` | varchar |
| `kind` | enum (`product` \| `dish` \| `service`) |
| `barcode` | varchar |
| `image_url` | text |
| `description` | text |
| `suggested_mrp` | numeric(12,2) |
| `is_veg` | boolean nullable |
| `is_active` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 9.2.1 `master_product_requests`

Vendor requests for missing master-catalogue products.

| Field | Type |
|---|---|
| `id` | UUID |
| `requested_by_user_id` | UUID |
| `vendor_id` | UUID nullable |
| `name` | varchar |
| `description` | text |
| `mrp` | numeric(12,2) |
| `image_url` | text nullable |
| `category_slug` | varchar |
| `status` | enum `PENDING` \| `APPROVED` \| `REJECTED` |
| `admin_notes` | text nullable |
| `master_product_id` | UUID nullable |
| `reviewed_at` | timestamptz nullable |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 9.3 `products`

Vendor-specific product catalogue entries.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `master_product_id` | UUID nullable |
| `category_id` | UUID |
| `name` | varchar |
| `description` | text |
| `image_asset_id` | UUID |
| `type` | enum |
| `price` | numeric(12,2) |
| `mrp` | numeric(12,2) |
| `is_available` | boolean |
| `is_active` | boolean |
| `needs_review` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Services are represented through the dedicated `services` table.

---

## 9.4 `inventory`

Availability and stock information.

| Field | Type |
|---|---|
| `id` | UUID |
| `product_id` | UUID |
| `quantity` | integer |
| `is_available` | boolean |
| `updated_at` | timestamptz |

Unique constraint:

```text
product_id
```

---

## 9.5 `product_price_history`

Historical price changes.

| Field | Type |
|---|---|
| `id` | UUID |
| `product_id` | UUID |
| `price` | numeric(12,2) |
| `mrp` | numeric(12,2) |
| `effective_from` | timestamptz |
| `effective_to` | timestamptz nullable |
| `created_at` | timestamptz |

---

## 9.6 `media_assets`

Metadata and references for object-storage files.

| Field | Type |
|---|---|
| `id` | UUID |
| `storage_key` | text |
| `url` | text |
| `mime_type` | varchar |
| `file_size` | bigint |
| `width` | integer |
| `height` | integer |
| `owner_type` | varchar |
| `owner_id` | UUID |
| `created_at` | timestamptz |

Binary files are not stored inside PostgreSQL.

---

# 10. Discovery Domain

## 10.1 `favorites`

Customer-saved vendors.

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `vendor_id` | UUID |
| `created_at` | timestamptz |

Unique constraint:

```text
(user_id, vendor_id)
```

---

## 10.2 `restock_requests`

Customer requests for unavailable products.

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `vendor_id` | UUID |
| `product_id` | UUID |
| `status` | enum |
| `requested_at` | timestamptz |
| `fulfilled_at` | timestamptz |
| `notified_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `REQUESTED`
- `FULFILLED`
- `CANCELLED`

---

# 11. Cart & Order Domain

## 11.1 `carts`

Active customer cart.

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `vendor_id` | UUID |
| `status` | enum |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `ACTIVE`
- `CONVERTED`
- `ABANDONED`

A cart belongs to one vendor. A customer may have one ACTIVE cart per vendor; checkout converts that shop's cart only.

---

## 11.2 `cart_items`

| Field | Type |
|---|---|
| `id` | UUID |
| `cart_id` | UUID |
| `product_id` | UUID |
| `quantity` | integer |
| `unit_price` | numeric(12,2) |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

`unit_price` is the price captured in the cart at that moment.

---

## 11.3 `orders`

Central operational entity.

| Field | Type |
|---|---|
| `id` | UUID |
| `order_number` | varchar unique |
| `user_id` | UUID |
| `vendor_id` | UUID |
| `delivery_partner_id` | UUID nullable |
| `payment_mode` | enum |
| `payment_status` | enum |
| `order_status` | enum |
| `fulfillment_type` | enum |
| `subtotal` | numeric(12,2) |
| `tax_amount` | numeric(12,2) |
| `delivery_fee` | numeric(12,2) |
| `platform_fee` | numeric(12,2) |
| `discount_amount` | numeric(12,2) |
| `total_amount` | numeric(12,2) |
| `coupon_id` | UUID nullable |
| `customer_address_id` | UUID nullable |
| `vendor_notes` | text |
| `customer_notes` | text |
| `expires_at` | timestamptz |
| `accepted_at` | timestamptz |
| `rejected_at` | timestamptz |
| `cancelled_at` | timestamptz |
| `delivered_at` | timestamptz |
| `completed_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

### Payment Modes

- `RAZORPAY`
- `DIRECT_UPI`
- `COD`

### Fulfillment Types

- `SELF_PICKUP`
- `VENDOR_DELIVERY`
- `PARTNER_DELIVERY`

### Payment Statuses

- `PENDING`
- `CAPTURED`
- `FAILED`
- `VENDOR_CONFIRMED`
- `REFUNDED`
- `DISPUTED`

### Order Statuses

- `INITIATED`
- `PENDING_VENDOR_ACCEPTANCE`
- `CONFIRMED`
- `PACKING`
- `OUT_FOR_DELIVERY`
- `DELIVERED`
- `CANCELLED`
- `REJECTED`
- `EXPIRED`
- `DISPUTED`
- `COMPLETED`

---

## 11.4 `order_items`

Immutable order-line snapshots.

| Field | Type |
|---|---|
| `id` | UUID |
| `order_id` | UUID |
| `product_id` | UUID nullable |
| `product_name_snapshot` | varchar |
| `quantity` | integer |
| `unit_price` | numeric(12,2) |
| `mrp` | numeric(12,2) |
| `discount_amount` | numeric(12,2) |
| `tax_amount` | numeric(12,2) |
| `line_total` | numeric(12,2) |
| `created_at` | timestamptz |

The product may later be renamed or deleted without affecting historical orders.

---

## 11.5 `order_status_history`

Auditable order lifecycle.

| Field | Type |
|---|---|
| `id` | UUID |
| `order_id` | UUID |
| `from_status` | enum nullable |
| `to_status` | enum |
| `changed_by_user_id` | UUID nullable |
| `reason` | text |
| `metadata` | jsonb |
| `created_at` | timestamptz |

Every meaningful state transition should create a history record.

---

# 12. Payment Domain

## 12.1 `payments`

Represents a payment attempt or transaction.

| Field | Type |
|---|---|
| `id` | UUID |
| `order_id` | UUID |
| `provider` | enum |
| `provider_payment_id` | varchar |
| `provider_order_id` | varchar |
| `payment_mode` | enum |
| `amount` | numeric(12,2) |
| `currency` | varchar |
| `status` | enum |
| `captured_at` | timestamptz |
| `failed_at` | timestamptz |
| `metadata` | jsonb |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Providers:

- `RAZORPAY`
- `DIRECT_UPI`
- `NONE`

---

## 12.2 `payment_events`

Webhook/event history.

| Field | Type |
|---|---|
| `id` | UUID |
| `provider` | varchar |
| `event_id` | varchar unique |
| `event_type` | varchar |
| `payment_id` | UUID nullable |
| `payload` | jsonb |
| `processed_at` | timestamptz |
| `created_at` | timestamptz |

`event_id` must be unique to guarantee webhook idempotency.

---

## 12.3 `refunds`

| Field | Type |
|---|---|
| `id` | UUID |
| `payment_id` | UUID |
| `order_id` | UUID |
| `provider_refund_id` | varchar |
| `amount` | numeric(12,2) |
| `reason` | text |
| `status` | enum |
| `initiated_at` | timestamptz |
| `completed_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Refunds must be processed idempotently.

---

# 13. Delivery Domain

## 13.1 `delivery_partners`

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `verification_status` | enum |
| `availability_status` | enum |
| `phone` | varchar |
| `vehicle_type` | varchar |
| `cash_in_hand` | numeric(12,2) |
| `cash_limit` | numeric(12,2) |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Availability:

- `ONLINE`
- `OFFLINE`
- `SUSPENDED`

---

## 13.2 `deliveries`

| Field | Type |
|---|---|
| `id` | UUID |
| `order_id` | UUID |
| `delivery_partner_id` | UUID |
| `delivery_type` | enum |
| `pickup_address` | jsonb |
| `delivery_address` | jsonb |
| `status` | enum |
| `assigned_at` | timestamptz |
| `picked_up_at` | timestamptz |
| `delivered_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Addresses are snapshotted because the customer's saved address may change after an order is placed.

---

## 13.3 `delivery_status_history`

| Field | Type |
|---|---|
| `id` | UUID |
| `delivery_id` | UUID |
| `from_status` | enum nullable |
| `to_status` | enum |
| `changed_by_user_id` | UUID nullable |
| `metadata` | jsonb |
| `created_at` | timestamptz |

---

# 14. Financial Domain

Financial architecture is intentionally separated from ordinary application data.

```mermaid
flowchart LR
    Order["Order"]
    Payment["Payment"]
    Ledger["Platform Ledger"]
    VendorWallet["Vendor Wallet"]
    DeliveryWallet["Delivery Wallet"]
    Settlement["Settlement"]

    Order --> Payment
    Payment --> Ledger
    Ledger --> VendorWallet
    Ledger --> DeliveryWallet
    VendorWallet --> Settlement
    DeliveryWallet --> Settlement
```

---

## 14.1 `wallets`

Used for vendor and delivery-partner balances.

| Field | Type |
|---|---|
| `id` | UUID |
| `owner_type` | enum |
| `owner_id` | UUID |
| `wallet_type` | enum |
| `current_balance` | numeric(12,2) |
| `currency` | varchar |
| `status` | enum |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Wallet types:

- `VENDOR`
- `DELIVERY_PARTNER`

`current_balance` is a cached value.

The transaction history remains the financial source of truth.

---

## 14.2 `wallet_transactions`

Immutable wallet movements.

| Field | Type |
|---|---|
| `id` | UUID |
| `wallet_id` | UUID |
| `type` | enum |
| `amount` | numeric(12,2) |
| `balance_before` | numeric(12,2) |
| `balance_after` | numeric(12,2) |
| `reference_type` | varchar |
| `reference_id` | UUID |
| `description` | text |
| `created_at` | timestamptz |

Types:

- `CREDIT`
- `DEBIT`
- `ADJUSTMENT`
- `REFUND`
- `SETTLEMENT`

---

## 14.3 `ledger_entries`

Platform-level financial ledger.

| Field | Type |
|---|---|
| `id` | UUID |
| `order_id` | UUID nullable |
| `account_type` | enum |
| `account_id` | UUID nullable |
| `entry_type` | enum |
| `amount` | numeric(12,2) |
| `reference_type` | varchar |
| `reference_id` | UUID |
| `description` | text |
| `created_at` | timestamptz |

Account types:

- `PLATFORM`
- `VENDOR`
- `DELIVERY_PARTNER`

Ledger entries are immutable.

---

## 14.4 `settlements`

Actual money settlement records.

| Field | Type |
|---|---|
| `id` | UUID |
| `wallet_id` | UUID |
| `beneficiary_type` | enum |
| `beneficiary_id` | UUID |
| `amount` | numeric(12,2) |
| `provider` | varchar |
| `provider_reference` | varchar |
| `status` | enum |
| `initiated_at` | timestamptz |
| `completed_at` | timestamptz |
| `failed_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `PENDING`
- `PROCESSING`
- `COMPLETED`
- `FAILED`

---

# 15. Coupon & Discount Domain

## 15.1 `coupons`

| Field | Type |
|---|---|
| `id` | UUID |
| `code` | varchar unique |
| `type` | enum |
| `funding_source` | enum |
| `discount_type` | enum |
| `discount_value` | numeric(12,2) |
| `maximum_discount` | numeric(12,2) |
| `minimum_order_value` | numeric(12,2) |
| `usage_limit` | integer |
| `per_user_limit` | integer |
| `starts_at` | timestamptz |
| `expires_at` | timestamptz |
| `is_active` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Funding source:

- `VENDOR`
- `PLATFORM`

Discount type:

- `PERCENTAGE`
- `FIXED_AMOUNT`
- `FREE_DELIVERY`

---

## 15.2 `coupon_redemptions`

| Field | Type |
|---|---|
| `id` | UUID |
| `coupon_id` | UUID |
| `user_id` | UUID |
| `order_id` | UUID |
| `discount_amount` | numeric(12,2) |
| `created_at` | timestamptz |

---

# 16. Advertising Domain

Advertising is separated from normal vendor/catalog records because it has its own lifecycle, wallet and accounting requirements.

## 16.1 `ad_products`

Defines available advertising products.

```text
SPONSORED_SEARCH
CATEGORY_BOOST
HOMEPAGE_BANNER
JOB_BOOST
```

| Field | Type |
|---|---|
| `id` | UUID |
| `name` | varchar |
| `type` | enum |
| `description` | text |
| `pricing_model` | enum |
| `price` | numeric(12,2) |
| `duration_hours` | integer |
| `is_active` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 16.2 `advertisements`

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `ad_product_id` | UUID |
| `target_type` | varchar |
| `target_id` | UUID |
| `budget` | numeric(12,2) |
| `spent_amount` | numeric(12,2) |
| `bid_amount` | numeric(12,2) |
| `starts_at` | timestamptz |
| `ends_at` | timestamptz |
| `status` | enum |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `DRAFT`
- `PENDING`
- `ACTIVE`
- `PAUSED`
- `COMPLETED`
- `REJECTED`
- `EXPIRED`

---

## 16.3 `ad_wallets`

Vendor advertising balance.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `balance` | numeric(12,2) |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

One active ad wallet per vendor.

---

## 16.4 `ad_wallet_transactions`

| Field | Type |
|---|---|
| `id` | UUID |
| `ad_wallet_id` | UUID |
| `type` | enum |
| `amount` | numeric(12,2) |
| `reference_type` | varchar |
| `reference_id` | UUID |
| `balance_before` | numeric(12,2) |
| `balance_after` | numeric(12,2) |
| `created_at` | timestamptz |

Types:

- `RECHARGE`
- `SPEND`
- `REFUND`
- `ADJUSTMENT`

---

## 16.5 `ad_events`

Tracks advertising performance.

| Field | Type |
|---|---|
| `id` | UUID |
| `advertisement_id` | UUID |
| `user_id` | UUID nullable |
| `event_type` | enum |
| `metadata` | jsonb |
| `created_at` | timestamptz |

Events:

- `IMPRESSION`
- `CLICK`
- `WHATSAPP_LEAD`
- `ORDER`
- `BOOKING`

---

# 17. Jobs Domain

## 17.1 `jobs`

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `category_id` | UUID |
| `title` | varchar |
| `description` | text |
| `employment_type` | varchar |
| `salary_min` | numeric(12,2) |
| `salary_max` | numeric(12,2) |
| `location` | text |
| `latitude` | numeric |
| `longitude` | numeric |
| `is_boosted` | boolean |
| `status` | enum |
| `expires_at` | timestamptz |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `ACTIVE`
- `PAUSED`
- `FILLED`
- `EXPIRED`

---

## 17.2 `job_applications`

| Field | Type |
|---|---|
| `id` | UUID |
| `job_id` | UUID |
| `user_id` | UUID |
| `status` | enum |
| `message` | text |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `APPLIED`
- `REVIEWING`
- `SHORTLISTED`
- `REJECTED`
- `HIRED`

---

# 18. Services & Booking Domain

## 18.1 `services`

Vendor-provided local services.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `category_id` | UUID |
| `name` | varchar |
| `description` | text |
| `price` | numeric(12,2) |
| `duration_minutes` | integer |
| `image_url` | text |
| `is_available` | boolean |
| `needs_review` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 18.2 `service_bookings`

| Field | Type |
|---|---|
| `id` | UUID |
| `service_id` | UUID |
| `user_id` | UUID |
| `vendor_id` | UUID |
| `scheduled_at` | timestamptz |
| `status` | enum |
| `amount` | numeric(12,2) |
| `notes` | text |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 18.3 `table_bookings`

Restaurant/table reservations.

| Field | Type |
|---|---|
| `id` | UUID |
| `vendor_id` | UUID |
| `user_id` | UUID |
| `booking_date` | date |
| `booking_time` | time |
| `guest_count` | integer |
| `status` | enum |
| `estimated_amount` | numeric(12,2) |
| `notes` | text |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `REQUESTED`
- `CONFIRMED`
- `CANCELLED`
- `COMPLETED`
- `NO_SHOW`

---

# 19. Trust & Safety Domain

## 19.1 `reviews`

| Field | Type |
|---|---|
| `id` | UUID |
| `order_id` | UUID |
| `user_id` | UUID |
| `vendor_id` | UUID |
| `rating` | integer |
| `comment` | text |
| `status` | enum |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Rating:

```text
1–5
```

A customer should only be able to review an eligible completed order.

---

## 19.2 `reports`

Customer/vendor issue reports.

| Field | Type |
|---|---|
| `id` | UUID |
| `reporter_user_id` | UUID |
| `vendor_id` | UUID nullable |
| `order_id` | UUID nullable |
| `reason` | enum |
| `description` | text |
| `status` | enum |
| `reviewed_by` | UUID nullable |
| `resolution` | text |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Initial reasons:

- `FRAUD`
- `FAKE_LISTING`

---

# 20. Communication Domain

Nazdikwala does not require a dedicated internal chat database.

Operational communication is handled primarily through external communication providers.

---

## 20.1 `notifications`

Application-level notification records.

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `type` | enum |
| `title` | varchar |
| `body` | text |
| `data` | jsonb |
| `read_at` | timestamptz |
| `created_at` | timestamptz |

Types:

- `ORDER_UPDATE`
- `RESTOCK`
- `PROMOTION`
- `JOB`
- `BOOKING`
- `SYSTEM`

---

## 20.2 `notification_deliveries`

Tracks delivery attempts.

| Field | Type |
|---|---|
| `id` | UUID |
| `notification_id` | UUID |
| `channel` | enum |
| `provider` | varchar |
| `provider_reference` | varchar |
| `status` | enum |
| `sent_at` | timestamptz |
| `delivered_at` | timestamptz |
| `failed_at` | timestamptz |
| `created_at` | timestamptz |

Channels:

- `PUSH`
- `SMS`
- `WHATSAPP`

---

## 20.3 `whatsapp_events`

Inbound/outbound WhatsApp event records.

| Field | Type |
|---|---|
| `id` | UUID |
| `provider` | varchar |
| `external_event_id` | varchar unique |
| `event_type` | varchar |
| `phone` | varchar |
| `user_id` | UUID nullable |
| `vendor_id` | UUID nullable |
| `order_id` | UUID nullable |
| `payload` | jsonb |
| `processed_at` | timestamptz |
| `created_at` | timestamptz |

`external_event_id` must be unique.

---

# 21. Subscription Domain

## 21.1 `subscription_plans`

| Field | Type |
|---|---|
| `id` | UUID |
| `name` | varchar |
| `description` | text |
| `price` | numeric(12,2) |
| `billing_period` | enum |
| `features` | jsonb |
| `is_active` | boolean |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

---

## 21.2 `subscriptions`

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID |
| `plan_id` | UUID |
| `status` | enum |
| `starts_at` | timestamptz |
| `expires_at` | timestamptz |
| `provider` | varchar |
| `provider_subscription_id` | varchar |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Statuses:

- `ACTIVE`
- `CANCELLED`
- `EXPIRED`
- `PENDING`

---

# 22. Administration & Audit

## 22.1 Admin Users

No separate `admin_users` table is required.

Admins are represented through:

```text
users.role = ADMIN
```

Administrative authorization belongs in the application authorization layer.

---

## 22.2 `audit_logs`

Important administrative and financial operations.

| Field | Type |
|---|---|
| `id` | UUID |
| `actor_user_id` | UUID nullable |
| `action` | varchar |
| `entity_type` | varchar |
| `entity_id` | UUID |
| `old_values` | jsonb |
| `new_values` | jsonb |
| `ip_address` | inet |
| `user_agent` | text |
| `created_at` | timestamptz |

Audit logs are especially important for:

- Financial adjustments
- Refunds
- Settlements
- Vendor verification
- Account suspension
- Advertisement activation
- Coupon changes
- Administrative changes

---

# 23. Order State Machines

## 23.1 Platform-Controlled / Razorpay Flow

```mermaid
stateDiagram-v2
    [*] --> INITIATED
    INITIATED --> PAYMENT_PENDING
    PAYMENT_PENDING --> PAID
    PAID --> VENDOR_ACCEPTED
    VENDOR_ACCEPTED --> PACKING
    PACKING --> OUT_FOR_DELIVERY
    OUT_FOR_DELIVERY --> DELIVERED
    DELIVERED --> COMPLETED

    PAID --> REJECTED
    REJECTED --> REFUND_INITIATED
    REFUND_INITIATED --> REFUNDED

    PAYMENT_PENDING --> CANCELLED
    VENDOR_ACCEPTED --> CANCELLED
```

The exact implementation may represent `PAID` using the payment status while the order status remains `CONFIRMED`.

The database must keep payment state and order state conceptually separate.

---

## 23.2 Direct P2P / QR Flow

```mermaid
stateDiagram-v2
    [*] --> INITIATED
    INITIATED --> PENDING_VENDOR_ACCEPTANCE
    PENDING_VENDOR_ACCEPTANCE --> CONFIRMED
    PENDING_VENDOR_ACCEPTANCE --> EXPIRED
    CONFIRMED --> PAYMENT_UNLOCKED
    PAYMENT_UNLOCKED --> CUSTOMER_MARKED_PAID
    CUSTOMER_MARKED_PAID --> VENDOR_PAYMENT_CONFIRMED
    VENDOR_PAYMENT_CONFIRMED --> PACKING
    PACKING --> FULFILLMENT
    FULFILLMENT --> COMPLETED

    CUSTOMER_MARKED_PAID --> DISPUTED
    DISPUTED --> RESOLVED
    DISPUTED --> CANCELLED
```

Unanswered vendor requests expire after the configured acceptance window.

---

## 23.3 Direct Payment Dispute

```mermaid
flowchart TD
    Paid["Customer marks payment as paid"]
    Dispute["Payment disputed"]
    Window["Resolution window"]
    Confirm["Vendor confirms payment"]
    Cancel["Order cancelled"]
    Resolve["Dispute resolved"]

    Paid --> Dispute
    Dispute --> Window
    Window --> Confirm
    Confirm --> Resolve
    Window --> Cancel
```

The dispute window should be configurable rather than hard-coded throughout the application.

---

# 24. Financial Invariants

These rules are mandatory.

## 24.1 Every Financial Movement Has a Reference

Examples:

```text
order_id
payment_id
settlement_id
advertisement_id
```

---

## 24.2 Wallet Balances Are Reconstructible

`wallet_transactions` must allow the wallet balance to be reconstructed.

`current_balance` is a cached value, not the sole source of truth.

---

## 24.3 Financial Records Are Immutable

Do not update historical financial amounts.

Use adjustment records.

---

## 24.4 Payment Webhooks Are Idempotent

A provider event must never create duplicate financial effects.

Use:

```text
payment_events.event_id UNIQUE
```

---

## 24.5 Refunds Are Idempotent

A retry from the payment provider must not create a second refund.

---

## 24.6 Settlements Are Idempotent

A settlement request must not be processed twice.

---

## 24.7 Completed Orders Require Valid Fulfillment

An order cannot become `COMPLETED` without a valid fulfillment path.

---

## 24.8 Platform-Funded Coupons

Platform-funded coupons must not be applied to unsupported direct P2P payment flows.

This rule must be enforced by the backend, not merely by the UI.

---

## 24.9 Direct P2P Separation

Direct P2P payments must not accidentally enter platform-controlled settlement flows.

---

## 24.10 Vendor and Delivery Earnings Remain Separate

Vendor earnings and delivery-partner earnings must be represented as distinct financial accounts/ledger entries.

---

# 25. Constraints & Indexing

Indexes should reflect actual access patterns rather than being added indiscriminately.

## Users

```text
users.phone
users.email
```

---

## Vendors

```text
vendors.unique_nazdikwala_id
vendors.category_id
vendors.operational_status
vendors.verification_status
vendors.latitude
vendors.longitude
```

---

## Products

```text
products.vendor_id
products.category_id
products.is_available
products.name
```

---

## Orders

```text
orders.user_id
orders.vendor_id
orders.delivery_partner_id
orders.order_status
orders.payment_status
orders.created_at
orders.order_number
```

---

## Payments

```text
payments.order_id
payments.provider_payment_id
payments.provider_order_id
```

---

## Deliveries

```text
deliveries.order_id
deliveries.delivery_partner_id
deliveries.status
```

---

## Jobs

```text
jobs.vendor_id
jobs.category_id
jobs.status
jobs.created_at
```

---

## Advertisements

```text
advertisements.vendor_id
advertisements.status
advertisements.starts_at
advertisements.ends_at
```

---

## Notifications

```text
notifications.user_id
notifications.read_at
notifications.created_at
```

---

## Important Uniqueness Constraints

At minimum:

```text
users.phone
categories.slug
vendors.unique_nazdikwala_id
orders.order_number
payment_events.event_id
whatsapp_events.external_event_id
favorites(user_id, vendor_id)
vendor_members(vendor_id, user_id)
inventory(product_id)
ad_wallets(vendor_id)
```

---

# 26. Geospatial Data

Nazdikwala is fundamentally hyperlocal.

The platform requires proximity-based discovery.

Initially store:

```text
latitude
longitude
```

for:

- Vendors
- Jobs
- Addresses

A PostGIS migration should only be introduced when the query requirements justify it.

The initial architecture should not add unnecessary infrastructure merely for theoretical scalability.

---

# 27. Object Storage

Binary files must not be stored directly in PostgreSQL.

Object storage contains:

- Vendor images
- Product images
- QR assets
- Menu images
- Job images
- Promotional banners
- User profile images
- AI-generated assets

PostgreSQL stores metadata and references:

```text
storage_key
url
mime_type
file_size
width
height
owner_type
owner_id
```

---

# 28. External Integrations

External integrations are isolated from the core domain.

```mermaid
flowchart LR
    Core["Nazdikwala Core"]

    Core --> Razorpay["Razorpay"]
    Core --> WhatsApp["WhatsApp Business API"]
    Core --> FCM["Firebase Cloud Messaging"]
    Core --> Billing["Billing Baba"]
    Core --> Storage["Object Storage"]
```

## Razorpay

Used for platform-controlled payments.

Provider identifiers must be stored in `payments`.

---

## WhatsApp

Used for operational communication and WhatsApp events.

Events are recorded in:

```text
whatsapp_events
```

---

## Firebase Cloud Messaging

Used for push delivery.

Device tokens are stored in:

```text
user_devices
```

Notification attempts are stored in:

```text
notification_deliveries
```

---

## Billing Baba

Vendor integration is represented through:

```text
vendor_integrations
```

The core Nazdikwala catalog remains the authoritative application model.

---

# 29. Future AI Data

AI-specific persistence should remain deliberately small.

Do not build a separate AI database.

When required, introduce:

## `ai_processing_jobs`

| Field | Type |
|---|---|
| `id` | UUID |
| `user_id` | UUID nullable |
| `vendor_id` | UUID nullable |
| `source_asset_id` | UUID |
| `output_asset_id` | UUID nullable |
| `operation` | varchar |
| `status` | enum |
| `provider` | varchar |
| `external_job_id` | varchar |
| `metadata` | jsonb |
| `created_at` | timestamptz |
| `updated_at` | timestamptz |

Potential operations:

- `VISUAL_SEARCH`
- `IMAGE_ENHANCEMENT`
- `CATALOG_GENERATION`
- `DEMAND_ANALYSIS`

This table should be introduced when the corresponding AI functionality actually requires asynchronous persistence.

---

# 30. Migration Strategy

All schema changes must be implemented through Drizzle migrations.

Never manually modify production tables.

```mermaid
flowchart LR
    Code["Drizzle Schema"]
    Generate["Generate Migration"]
    Review["Review Migration"]
    Local["Run Locally"]
    Test["Run Tests"]
    Deploy["Deploy Migration"]
    Production[("Production PostgreSQL")]

    Code --> Generate
    Generate --> Review
    Review --> Local
    Local --> Test
    Test --> Deploy
    Deploy --> Production
```

## Standard Workflow

1. Modify Drizzle schema
2. Generate migration
3. Review migration
4. Run migration locally
5. Run tests
6. Commit schema + migration
7. Deploy migration

Migration files must be committed to Git.

---

# 31. Seed Data

Development seed data may contain:

- Categories
- Sample master products
- Advertisement products
- Subscription plans
- Development admin account

Platform categories and `master_products` seed is bootstrap-only (`onConflictDoNothing`). Later seeds do not overwrite admin writes.

Never store the following inside seed files:

- Production passwords
- Production API keys
- Production database URLs
- Razorpay secrets
- WhatsApp credentials
- Firebase credentials

---

# 32. Implementation Order

The database should be implemented in dependency order.

## Phase 1 — Foundation

```text
users
user_devices
user_addresses
categories
media_assets
```

## Phase 2 — Vendor

```text
vendors
vendor_members
vendor_payment_profiles
vendor_integrations
```

## Phase 3 — Catalog

```text
master_products
products
inventory
product_price_history
services
```

## Phase 4 — Discovery

```text
favorites
restock_requests
```

## Phase 5 — Cart & Orders

```text
carts
cart_items
orders
order_items
order_status_history
```

## Phase 6 — Payments

```text
payments
payment_events
refunds
```

## Phase 7 — Delivery

```text
delivery_partners
deliveries
delivery_status_history
```

## Phase 8 — Financial

```text
wallets
wallet_transactions
ledger_entries
settlements
```

## Phase 9 — Discounts

```text
coupons
coupon_redemptions
```

## Phase 10 — Advertising

```text
ad_products
advertisements
ad_wallets
ad_wallet_transactions
ad_events
```

## Phase 11 — Jobs & Bookings

```text
jobs
job_applications
service_bookings
table_bookings
```

## Phase 12 — Trust & Communication

```text
reviews
reports
notifications
notification_deliveries
whatsapp_events
```

## Phase 13 — Subscriptions & Administration

```text
subscription_plans
subscriptions
audit_logs
```

## Phase 14 — Future Extensions

Only when required:

```text
ai_processing_jobs
integration_sync_runs
```

---

# 33. Out of Scope

The database does not include:

- Redis
- MongoDB
- Firebase as the primary database
- A separate database for each application
- A separate database for the admin panel
- An internal chat database
- Search-engine-specific tables
- Recommendation-engine-specific tables
- Object files stored directly in PostgreSQL
- Duplicated vendor databases
- Duplicated customer databases
- A separate database for Flutter and Next.js clients

All applications communicate with the same Fastify API.

---

# 34. Schema Status

This document defines the target database architecture.

A table appearing in this document does not automatically mean that it has already been implemented.

Implementation status should be tracked separately through:

- Drizzle schema files
- Migration files
- Git history
- Development tasks

## Related Canonical Documentation

```text
docs/PRD.md
docs/ARCHITECTURE.md
docs/DATABASE.md
docs/API.md
docs/DEPLOYMENT.md
```

## Recommended Documentation Hierarchy

```mermaid
flowchart TD
    PRD["PRD.md<br/>What the product does"]
    Architecture["ARCHITECTURE.md<br/>How the system is structured"]
    Database["DATABASE.md<br/>How persistent data is structured"]
    API["API.md<br/>How clients communicate"]
    Deployment["DEPLOYMENT.md<br/>How the system runs"]

    PRD --> Architecture
    Architecture --> Database
    Architecture --> API
    Architecture --> Deployment
    Database --> API
```

The PRD defines product requirements.

The architecture document defines system boundaries.

This document defines persistent data architecture.

The API document defines communication contracts.

The deployment document defines infrastructure and runtime configuration.