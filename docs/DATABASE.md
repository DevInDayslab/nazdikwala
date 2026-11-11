# Nazdikwala Database Architecture & Schema

## 1. Purpose

This document defines the canonical PostgreSQL database architecture for Nazdikwala.

The database is the source of truth for:

- users and authentication-related identity
- vendors and vendor profiles
- vendor catalogs
- products and services
- inventory and availability
- orders and order items
- payments and refunds
- delivery and fulfillment
- vendor and delivery-partner wallets
- platform financial ledger
- settlements
- advertising and ad wallets
- coupons and discounts
- jobs and applications
- table bookings
- reviews and reports
- notifications
- restock requests
- integrations
- audit and operational records

The schema is implemented using:

- PostgreSQL
- Drizzle ORM
- PostgreSQL driver
- TypeScript
- Fastify backend

There are currently no production tables implemented unless explicitly created through migrations.

---

# 2. Database Principles

## 2.1 PostgreSQL is the source of truth

All persistent business state must be stored in PostgreSQL.

The API, Flutter applications, Next.js applications, notification providers,
payment providers, and external integrations must not become the source of truth.

---

## 2.2 Financial data must be immutable

Financial records must never be silently overwritten.

Examples:

- wallet transactions
- ledger entries
- payment records
- refunds
- settlements
- ad-wallet transactions

Corrections must be represented by new transactions or adjustment records.

---

## 2.3 Money representation

All monetary values must use PostgreSQL `numeric` / Drizzle decimal representation.

Never use JavaScript floating-point numbers as the persisted representation of money.

Recommended:

    numeric(12,2)

Examples:

- product price
- delivery fee
- platform fee
- discount
- payment amount
- wallet balance
- settlement amount

---

## 2.4 Timestamps

All timestamps should be stored as timezone-aware timestamps.

Recommended PostgreSQL type:

    timestamptz

Every major entity should have:

- created_at
- updated_at

Where applicable, lifecycle timestamps should also exist:

- accepted_at
- rejected_at
- cancelled_at
- delivered_at
- expired_at
- completed_at

---

## 2.5 IDs

Use UUIDs as internal primary keys unless there is a strong reason to use another identifier.

Business-facing identifiers must be separate from internal database IDs.

Examples:

- user.id
- vendor.id
- order.id

versus:

- vendor.nazdikwala_id
- order.order_number

The public/business identifiers must not expose database implementation details.

---

# 3. High-Level Domain Model

The database is divided into the following domains.

## Identity

- users
- user_devices
- user_addresses

## Vendor

- vendors
- vendor_members
- vendor_payment_profiles
- vendor_integrations

## Catalog

- categories
- master_products
- master_product_requests
- products
- vendor_products
- inventory
- media_assets
- product_price_history

## Discovery

- favorites
- restock_requests
- search/discovery-related ad records

## Orders

- carts
- cart_items
- orders
- order_items
- order_status_history

## Payments

- payments
- refunds
- payment_events

## Delivery

- delivery_partners
- deliveries
- delivery_status_history

## Financial

- wallets
- wallet_transactions
- ledger_entries
- settlements

## Discounts

- coupons
- coupon_redemptions
- vendor_offers

## Advertising

- ad_products
- advertisements
- ad_wallets
- ad_wallet_transactions
- ad_events

## Jobs

- jobs
- job_applications

## Services / Bookings

- services
- service_bookings
- table_bookings
- event_tickets

## Trust & Safety

- reviews
- reports

## Communication

- notifications
- notification_deliveries
- whatsapp_events

## Subscriptions

- subscription_plans
- subscriptions

## Administration

- admin_users / admin roles
- audit_logs

---

# 4. Identity Domain

## 4.1 users

Represents a person using the Nazdikwala platform.

Fields:

- id
- phone
- email
- name
- profile_image
- role
- is_verified
- is_active
- orders_count
- created_at
- updated_at

Recommended role values:

- CUSTOMER
- VENDOR
- DELIVERY_PARTNER
- ADMIN

A user may have multiple operational relationships, so role should not
be used as the sole mechanism for authorization.

---

## 4.2 user_devices

Stores mobile device information required for push notifications.

Fields:

- id
- user_id
- device_token
- platform
- app_version
- is_active
- last_seen_at
- created_at
- updated_at

Relationship:

    users 1 ──── N user_devices

---

## 4.3 user_addresses

Stores saved customer addresses.

Fields:

- id
- user_id
- label
- address_line
- landmark
- city
- state
- postal_code
- latitude
- longitude
- is_default
- created_at
- updated_at

Relationship:

    users 1 ──── N user_addresses

---

# 5. Vendor Domain

## 5.1 vendors

Represents a shop/business/service provider.

Fields:

- id
- owner_user_id
- name
- description
- phone
- whatsapp_number
- unique_nazdikwala_id
- qr_code_asset_id
- category_id
- verification_status
- operational_status
- is_late_night
- rating_average
- rating_count
- completed_orders_count
- latitude
- longitude
- address
- city
- state
- postal_code
- payment_mode
- upi_id
- upi_qr_asset_id
- created_at
- updated_at

Operational status:

- OPEN
- CLOSED
- BUSY

Verification status:

- PENDING
- VERIFIED
- REJECTED
- SUSPENDED

Payment mode:

- RAZORPAY
- DIRECT_UPI
- COD

The PRD explicitly requires vendor live-status controls, verification,
ratings, order counts, unique IDs, QR routing, and payment-flow separation.
Nazdikwala_PRD_Final(1).pdf

Relationship:

    users 1 ──── N vendors
    vendors N ──── 1 categories

---

## 5.2 vendor_members

Allows multiple authorized users to operate a vendor account.

Fields:

- id
- vendor_id
- user_id
- role
- created_at

Roles:

- OWNER
- MANAGER
- STAFF

---

## 5.3 vendor_payment_profiles

Stores payment-related configuration separately from the public vendor profile.

Fields:

- id
- vendor_id
- payment_flow
- razorpay_account_reference
- upi_id
- upi_qr_asset_id
- is_verified
- created_at
- updated_at

Sensitive payment-provider information must never be exposed to clients
unless explicitly required.

---

## 5.4 vendor_integrations

Stores external system connections.

Fields:

- id
- vendor_id
- provider
- external_account_id
- status
- configuration
- last_synced_at
- created_at
- updated_at

Initial provider:

- BILLING_BABA

The PRD explicitly requires Billing Baba synchronization for supported vendors.
Nazdikwala Mobile Screens.pdf

---

# 6. Catalog Domain

## 6.1 categories

Stores platform categories.

Examples:

- Shops
- Food
- Services
- Jobs
- Events
- Salons
- Plumbers
- Electronics
- Grocery

Fields:

- id
- parent_id
- name
- slug
- description
- icon
- is_active
- created_at
- updated_at

Supports hierarchical categories.

---

## 6.2 master_products

Global product / dish / service catalogue seeded from per-department JSON files under `backend/src/db/seed/catalogues/`. Seed inserts missing SKUs only (`onConflictDoNothing`); later seeds do not overwrite admin edits. Placeholder images live in `backend/static/master-catalog/` and are stored as `image_url` (`/static/master-catalog/{file}.png`). Admin create/update is the source of truth after bootstrap.

Fields:

- id
- sku (unique)
- name
- brand
- category_slug
- section
- quantity_label
- kind (`product` | `dish` | `service`)
- barcode
- image_url
- description
- suggested_mrp
- is_veg
- is_active
- created_at
- updated_at

Lodging departments (`hotels-stays`, `pg-rooms`) are not SKU catalogues.

---

## 6.2.1 master_product_requests

Legacy vendor requests to expand the global master list. Onboarding no longer uses this wait-gate; custom items go live with `products.needs_review` / `services.needs_review` instead.

Fields:

- id
- requested_by_user_id
- vendor_id (nullable until the shop profile exists)
- name
- description
- mrp
- image_url (optional)
- category_slug
- status
- admin_notes
- master_product_id
- reviewed_at
- created_at
- updated_at

Statuses:

- PENDING
- APPROVED
- REJECTED

Approving a request creates a `master_products` row.

---

## 6.3 products

Vendor-owned catalog entries.

Fields:

- id
- vendor_id
- master_product_id
- category_id
- name
- description
- image_asset_id
- type
- price
- mrp
- is_available
- is_active
- needs_review (true for custom adds; customer catalogue ignores this flag)
- created_at
- updated_at

Types:

- PRODUCT
- SERVICE

---

## 6.4 inventory

Tracks availability and stock.

Fields:

- id
- product_id
- quantity
- is_available
- updated_at

The PRD explicitly requires an out-of-stock toggle and bulk inventory updates.
Nazdikwala_PRD_Final.pdf

---

## 6.5 product_price_history

Tracks historical product pricing.

Fields:

- id
- product_id
- price
- mrp
- effective_from
- effective_to
- created_at

This supports the customer-facing price-history feature specified in the PRD.

---

## 6.6 media_assets

Stores references to images and other object-storage files.

Fields:

- id
- storage_key
- url
- mime_type
- file_size
- width
- height
- owner_type
- owner_id
- created_at

Actual binary files are stored in Railway object storage, not PostgreSQL.

---

# 7. Discovery Domain

## 7.1 favorites

Stores shops saved by users.

Fields:

- id
- user_id
- vendor_id
- created_at

Unique constraint:

    (user_id, vendor_id)

The PRD's default discovery algorithm explicitly prioritizes saved/favorite shops.
Nazdikwala_PRD_Final(1).pdf

---

## 7.2 restock_requests

Stores customer demand for unavailable products.

Fields:

- id
- user_id
- vendor_id
- product_id
- status
- requested_at
- fulfilled_at
- notified_at
- created_at
- updated_at

Statuses:

- REQUESTED
- FULFILLED
- CANCELLED

The PRD explicitly describes customers requesting out-of-stock items and
vendors being notified when demand exists. Nazdikwala_PRD_Final(1).pdf

---

# 8. Cart Domain

## 8.1 carts

Fields:

- id
- user_id
- vendor_id
- status
- created_at
- updated_at

Statuses:

- ACTIVE
- CONVERTED
- ABANDONED

---

## 8.2 cart_items

Fields:

- id
- cart_id
- product_id
- quantity
- unit_price
- created_at
- updated_at

The stored unit price is a snapshot and must not change when the product price
changes later.

---

# 9. Order Domain

## 9.1 orders

The central operational entity and source of truth for an order.

Fields:

- id
- order_number
- user_id
- vendor_id
- delivery_partner_id
- payment_mode
- payment_status
- order_status
- fulfillment_type
- subtotal
- tax_amount
- delivery_fee
- platform_fee
- discount_amount
- total_amount
- coupon_id
- customer_address_id
- vendor_notes
- customer_notes
- expires_at
- accepted_at
- rejected_at
- cancelled_at
- delivered_at
- created_at
- updated_at

Payment modes:

- RAZORPAY
- DIRECT_UPI
- COD

Fulfillment types:

- SELF_PICKUP
- VENDOR_DELIVERY
- PARTNER_DELIVERY

Payment statuses:

- PENDING
- CAPTURED
- FAILED
- VENDOR_CONFIRMED
- REFUNDED
- DISPUTED

Order states should include:

- INITIATED
- PENDING_VENDOR_ACCEPTANCE
- CONFIRMED
- PACKING
- OUT_FOR_DELIVERY
- DELIVERED
- CANCELLED
- REJECTED
- EXPIRED
- DISPUTED
- COMPLETED

The PRD explicitly defines the order lifecycle and the separate payment flows.
Nazdikwala_PRD_Final(1).pdf

---

## 9.2 order_items

Stores immutable order-line snapshots.

Fields:

- id
- order_id
- product_id
- product_name_snapshot
- quantity
- unit_price
- mrp
- discount_amount
- tax_amount
- line_total
- created_at

Never depend on the current product name or price to reconstruct an old order.

---

## 9.3 order_status_history

Every important order-state transition should be recorded.

Fields:

- id
- order_id
- from_status
- to_status
- changed_by_user_id
- reason
- metadata
- created_at

This provides an auditable order timeline.

---

# 10. Payment Domain

## 10.1 payments

Represents payment attempts and successful transactions.

Fields:

- id
- order_id
- provider
- provider_payment_id
- provider_order_id
- payment_mode
- amount
- currency
- status
- captured_at
- failed_at
- metadata
- created_at
- updated_at

Provider:

- RAZORPAY
- DIRECT_UPI
- NONE

---

## 10.2 payment_events

Stores webhook/event records.

Fields:

- id
- provider
- event_id
- event_type
- payment_id
- payload
- processed_at
- created_at

`event_id` must be unique for idempotency.

---

## 10.3 refunds

Fields:

- id
- payment_id
- order_id
- provider_refund_id
- amount
- reason
- status
- initiated_at
- completed_at
- created_at
- updated_at

For platform-controlled payments, refunds are routed through Razorpay.
For direct P2P transactions, the PRD states that refunds are handled directly
with the vendor. Nazdeekwala_PRD.pdf

---

# 11. Delivery Domain

## 11.1 delivery_partners

Delivery partners are treated as independent participants in the financial
ecosystem.

Fields:

- id
- user_id
- verification_status
- availability_status
- phone
- vehicle_type
- cash_in_hand
- cash_limit
- created_at
- updated_at

Availability:

- ONLINE
- OFFLINE
- SUSPENDED

---

## 11.2 deliveries

Fields:

- id
- order_id
- delivery_partner_id
- delivery_type
- pickup_address
- delivery_address
- status
- assigned_at
- picked_up_at
- delivered_at
- created_at
- updated_at

---

## 11.3 delivery_status_history

Fields:

- id
- delivery_id
- from_status
- to_status
- changed_by_user_id
- metadata
- created_at

---

# 12. Financial Domain

Financial architecture is critical and must be treated separately from ordinary
application data.

The PRD explicitly requires:

1. Orders as the financial source of truth
2. Platform Master Ledger
3. Vendor Virtual Wallet
4. Delivery Virtual Wallet

download-after-desktop.pdf

---

## 12.1 wallets

Generic wallet account.

Fields:

- id
- owner_type
- owner_id
- wallet_type
- current_balance
- currency
- status
- created_at
- updated_at

Wallet types:

- CUSTOMER
- VENDOR
- DELIVERY_PARTNER
- AD

Customer prepaid wallets are a product extension used for customer top-ups.
Vendor, delivery-partner, and ad wallets remain settlement/monetization accounts.

Do not rely on `current_balance` alone for financial truth.

---

## 12.2 wallet_transactions

Immutable wallet movements.

Fields:

- id
- wallet_id
- type
- amount
- balance_before
- balance_after
- reference_type
- reference_id
- description
- created_at

Types:

- CREDIT
- DEBIT
- ADJUSTMENT
- REFUND
- SETTLEMENT

---

## 12.3 ledger_entries

Platform-level financial ledger.

Fields:

- id
- order_id
- account_type
- account_id
- entry_type
- amount
- reference_type
- reference_id
- description
- created_at

Account types:

- PLATFORM
- VENDOR
- DELIVERY_PARTNER
- CUSTOMER

The ledger must support reconciliation between captured funds,
vendor earnings, delivery earnings, platform fees, refunds and settlements.

---

## 12.4 settlements

Tracks money transferred from virtual balances to actual bank accounts.

Fields:

- id
- wallet_id
- beneficiary_type
- beneficiary_id
- amount
- provider
- provider_reference
- status
- initiated_at
- completed_at
- failed_at
- created_at
- updated_at

Statuses:

- PENDING
- PROCESSING
- COMPLETED
- FAILED

The PRD specifies end-of-day / T+1 / T+2 settlement behavior for platform-controlled
transactions. Nazdikwala_PRD_Final(1).pdf

---

# 13. Coupon & Discount Domain

## 13.1 coupons

Fields:

- id
- code
- type
- funding_source
- discount_type
- discount_value
- maximum_discount
- minimum_order_value
- usage_limit
- per_user_limit
- starts_at
- expires_at
- is_active
- created_at
- updated_at

Funding source:

- VENDOR
- PLATFORM

Discount type:

- PERCENTAGE
- FIXED_AMOUNT
- FREE_DELIVERY

---

## 13.2 coupon_redemptions

Fields:

- id
- coupon_id
- user_id
- order_id
- discount_amount
- created_at

Unique constraints should prevent duplicate redemption when the coupon
configuration requires it.

The PRD explicitly separates vendor-funded and platform-funded discounts and
restricts platform-funded coupons from direct P2P/QR orders. Nazdikwala Mobile Screens.pdf

---

# 14. Advertising Domain

## 14.1 ad_products

Defines the four ad products.

Types:

- SPONSORED_SEARCH
- CATEGORY_BOOST
- HOMEPAGE_BANNER
- JOB_BOOST

The live schema uses `ad_campaigns` + `ads.ad_type`: `SPONSORED_VENDOR`, `SPONSORED_PRODUCT`, `CATEGORY_BOOST`, `JOB_BOOST`. There is no `ad_products` price-pack table; vendors set a max CPC and placements run a GSP auction.

The PRD specifies these four products and their pricing/duration models.
Nazdikwala_PRD_Final(1).pdf

---

## 14.2 advertisements

Fields:

- id
- vendor_id
- ad_product_id
- target_type
- target_id
- budget
- spent_amount
- bid_amount
- starts_at
- ends_at
- status
- created_at
- updated_at

Statuses:

- DRAFT
- PENDING
- ACTIVE
- PAUSED
- COMPLETED
- REJECTED
- EXPIRED

Implemented `ad_campaign_status`: `DRAFT`, `PENDING`, `ACTIVE`, `PAUSED`, `COMPLETED`, `REJECTED`. Create with `submit: true` stays `PENDING` until `POST /v1/admin/ad-campaigns/{id}/review`. `ads.category_id` and `ads.job_id` target category/job boosts. Job boost is derived at serve time from eligible `JOB_BOOST` ads; do not treat `jobs.is_boosted` as source of truth.

---

## 14.3 ad_wallets

Fields:

- id
- vendor_id
- balance
- created_at
- updated_at

---

## 14.4 ad_wallet_transactions

Fields:

- id
- ad_wallet_id
- type
- amount
- reference_type
- reference_id
- balance_before
- balance_after
- created_at

Types:

- RECHARGE
- SPEND
- REFUND
- ADJUSTMENT

The PRD defines a vendor Ad Wallet. This is the unified `wallets` row with
`owner_type=VENDOR` and `wallet_type=AD` (not a separate `ad_wallets` table).
Vendors top up via Razorpay (`POST /v1/ads/wallet/top-ups`); click charges
debit that balance (`reference_type=AD_CLICK`). Campaign `budget_minor` is a
cap only — nothing is held on campaign create. Serving/charging is refused
when the Ad Wallet cannot cover the campaign bid. Click debit uses the GSP
clearing price stored on the impression (`ad_events.clearing_price_minor`),
not `clicks * current bid`.

---

## 14.5 ad_events

Tracks advertising performance.

Fields:

- id
- advertisement_id
- user_id
- event_type
- metadata
- created_at

Implemented `ad_events` also stores `placement` (`home` \| `search` \| `category` \| `jobs`) and `clearing_price_minor` (set on impression for auction winners, copied onto the click charge).

Event types:

- IMPRESSION
- CLICK
- WHATSAPP_LEAD
- ORDER
- BOOKING

The PRD specifically requires impressions, catalog/menu clicks and WhatsApp
conversions to be visible to vendors. Nazdikwala_PRD_Final(1).pdf

---

# 15. Jobs Domain

## 15.1 jobs

Fields:

- id
- vendor_id
- category_id
- title
- description
- employment_type
- salary_min
- salary_max
- location
- latitude
- longitude
- is_boosted
- status
- expires_at
- created_at
- updated_at

Statuses:

- ACTIVE
- PAUSED
- FILLED
- EXPIRED

---

## 15.2 job_applications

Fields:

- id
- job_id
- user_id
- status
- message
- created_at
- updated_at

Statuses:

- APPLIED
- REVIEWING
- SHORTLISTED
- REJECTED
- HIRED

The PRD identifies local jobs below ₹20K as a dedicated platform vertical and
also defines Job Boost advertising. Nazdikwala_PRD_Final(1).pdf

---

# 16. Services & Booking Domain

## 16.1 services

For vendor-provided local services.

Fields:

- id
- vendor_id
- category_id
- name
- description
- price
- duration_minutes
- image_url
- is_available
- needs_review (true for custom adds; customer catalogue ignores this flag)
- created_at
- updated_at

---

## 16.2 service_bookings

Fields:

- id
- service_id
- user_id
- vendor_id
- scheduled_at
- status
- amount
- notes
- created_at
- updated_at

---

## 16.3 table_bookings

For restaurant/table reservations.

Fields:

- id
- vendor_id
- user_id
- booking_date
- booking_time
- guest_count
- status
- estimated_amount
- notes
- created_at
- updated_at

Statuses:

- REQUESTED
- CONFIRMED
- CANCELLED
- COMPLETED
- NO_SHOW

The PRD includes dining and table bookings as an expansion vertical. Nazdikwala_PRD_Final(1).pdf

---

## 16.4 event_tickets

One row per attendee. A multi-quantity purchase shares `purchase_id` and Razorpay order id; each row has its own `ticket_code` and signed `qrPayload` (computed, not stored).

Fields:

- id
- purchase_id
- user_id
- event_id
- quantity (always 1 per row)
- ticket_code
- status
- amount (minor units)
- provider_order_id
- provider_payment_id
- created_at
- updated_at

Statuses:

- PENDING — unpaid / payment not confirmed
- CONFIRMED — payment captured
- CANCELLED — cancelled before payment completed
- USED — gate scan consumed the ticket
- REFUNDED — captured payment returned via Razorpay refund

`CANCELLED` vs `REFUNDED` matches order payments: unpaid cancel is `CANCELLED`; captured money returned is `REFUNDED`.

Migrations: `0014_event_tickets.sql`, then `0015_event_ticket_qr_refund.sql`.

---

# 17. Review & Trust Domain

## 17.1 reviews

Fields:

- id
- order_id
- user_id
- vendor_id
- rating
- comment
- status
- created_at
- updated_at

Rating:

    1–5

Only users associated with an eligible completed purchase should be allowed
to submit an order review.

---

## 17.2 reports

Fields:

- id
- reporter_user_id
- vendor_id
- reported_user_id (nullable; customer subject when a vendor files the report)
- order_id
- reason
- description
- status
- reviewed_by
- resolution
- created_at
- updated_at

Initial report reasons:

- FRAUD
- FAKE_LISTING

These are explicitly defined by the PRD. Nazdikwala_PRD_Final(1).pdf

---

# 18. Communication Domain

In-app SSE chat (`/v1/conversations` and conversation message streams) is the
primary customer–vendor channel.

WhatsApp is used for operational jobs and order actions (templates, interactive
vendor accept/reject, job contact), not as the primary chat inbox. FCM is for
push engagement; SMS remains OTP/critical fallback. The original PRD preferred
WhatsApp-first ops; the implemented product uses in-app chat for conversations.

---

## 18.1 notifications

Fields:

- id
- user_id
- type
- title
- body
- data
- read_at
- created_at

Types may include:

- ORDER_UPDATE
- RESTOCK
- PROMOTION
- JOB
- BOOKING
- SYSTEM

---

## 18.2 notification_deliveries

Tracks delivery attempts.

Fields:

- id
- notification_id
- channel
- provider
- provider_reference
- status
- sent_at
- delivered_at
- failed_at
- created_at

Channels:

- PUSH
- SMS
- WHATSAPP

---

## 18.3 whatsapp_events

Stores inbound/outbound WhatsApp events required for operational flows.

Fields:

- id
- provider
- external_event_id
- event_type
- phone
- user_id
- vendor_id
- order_id
- payload
- processed_at
- created_at

`external_event_id` must be unique.

---

# 19. Subscription Domain

## 19.1 subscription_plans

Fields:

- id
- name
- description
- price
- billing_period
- features
- is_active
- created_at
- updated_at

---

## 19.2 subscriptions

Fields:

- id
- user_id
- plan_id
- status
- starts_at
- expires_at
- provider
- provider_subscription_id
- created_at
- updated_at

Statuses:

- ACTIVE
- CANCELLED
- EXPIRED
- PENDING

The PRD identifies subscriptions/premium functionality as part of the monetization
strategy and expanded discovery experience.

---

# 20. Audit Domain

## 20.1 audit_logs

Important administrative and financial actions should be auditable.

Fields:

- id
- actor_user_id
- action
- entity_type
- entity_id
- old_values
- new_values
- ip_address
- user_agent
- created_at

Audit logging is particularly important for:

- financial adjustments
- refunds
- settlements
- vendor verification
- account suspension
- ad activation
- coupon creation
- administrative changes

---

# 21. Important Relationships

High-level relationship map:

    User
     │
     ├── Addresses
     ├── Devices
     ├── Favorites
     ├── Restock Requests
     ├── Orders
     ├── Reviews
     ├── Jobs Applications
     ├── Service Bookings
     ├── Table Bookings
     └── Notifications

    Vendor
     │
     ├── Products
     ├── Services
     ├── Jobs
     ├── Orders
     ├── Reviews
     ├── Coupons
     ├── Advertisements
     ├── Ad Wallet
     ├── Vendor Wallet
     └── Integrations

    Order
     │
     ├── Order Items
     ├── Payment
     ├── Refund
     ├── Delivery
     ├── Status History
     ├── Ledger Entries
     └── Review

    Wallet
     │
     ├── Wallet Transactions
     └── Settlements

    Advertisement
     │
     ├── Ad Wallet Transactions
     └── Ad Events

---

# 22. Order State Machine

## Platform-Controlled / Razorpay

    INITIATED
        ↓
    PAYMENT_PENDING
        ↓
    PAID
        ↓
    VENDOR_ACCEPTED
        ↓
    PACKING
        ↓
    OUT_FOR_DELIVERY
        ↓
    DELIVERED
        ↓
    COMPLETED

If vendor rejects after payment:

    PAID
      ↓
    REJECTED
      ↓
    REFUND_INITIATED
      ↓
    REFUNDED

The PRD explicitly specifies Pay First → Accept → Fulfill for platform-controlled
vendors and automatic refund initiation when the vendor rejects. Nazdikwala_PRD_Final(1).pdf

---

## Direct P2P / QR

    INITIATED
        ↓
    PENDING_VENDOR_ACCEPTANCE
        ↓
    CONFIRMED
        ↓
    PAYMENT_UNLOCKED
        ↓
    CUSTOMER_MARKED_PAID
        ↓
    VENDOR_PAYMENT_CONFIRMED
        ↓
    PACKING
        ↓
    FULFILLMENT
        ↓
    COMPLETED

If vendor does not respond:

    PENDING_VENDOR_ACCEPTANCE
        ↓
    EXPIRED

The PRD specifies a five-minute expiry window for unanswered order requests.
Nazdikwala_PRD_Final(1).pdf

---

# 23. Direct P2P Dispute State

If the customer claims payment but the vendor does not confirm:

    CUSTOMER_MARKED_PAID
            ↓
        DISPUTED
            ↓
        15-MINUTE
        RESOLUTION WINDOW
            ↓
      ┌─────┴─────┐
      ↓           ↓
   RESOLVED    CANCELLED

The PRD specifies the 15-minute dispute-resolution window. Nazdikwala_PRD_Final.pdf

---

# 24. Financial Invariants

The following rules are mandatory.

## Rule 1

Every financial movement must have a reference.

Example:

    order_id
    payment_id
    settlement_id
    ad_id

---

## Rule 2

Wallet balance must be reconstructible from wallet transactions.

---

## Rule 3

Ledger records must never be deleted.

---

## Rule 4

Payment webhooks must be idempotent.

---

## Rule 5

Refund processing must be idempotent.

---

## Rule 6

Settlement processing must be idempotent.

---

## Rule 7

An order cannot be marked COMPLETED without a valid fulfillment path.

---

## Rule 8

Platform-funded coupons cannot be applied to DIRECT_UPI orders.

This is an explicit PRD requirement. Nazdikwala Mobile Screens.pdf

---

## Rule 9

Direct P2P payments must not create platform-controlled settlement records.

---

## Rule 10

Vendor and delivery earnings must be represented separately.

---

# 25. Indexing Strategy

Indexes should be created based on actual query patterns.

Important initial indexes:

## Users

- users.phone
- users.email

## Vendors

- vendors.unique_nazdikwala_id
- vendors.category_id
- vendors.operational_status
- vendors.verification_status
- vendors.latitude / longitude

## Products

- products.vendor_id
- products.category_id
- products.is_available
- products.name

## Orders

- orders.user_id
- orders.vendor_id
- orders.delivery_partner_id
- orders.order_status
- orders.payment_status
- orders.created_at

## Payments

- payments.order_id
- payments.provider_payment_id

## Deliveries

- deliveries.order_id
- deliveries.delivery_partner_id
- deliveries.status

## Jobs

- jobs.vendor_id
- jobs.category_id
- jobs.status
- jobs.created_at

## Advertisements

- advertisements.vendor_id
- advertisements.status
- advertisements.starts_at
- advertisements.ends_at

## Notifications

- notifications.user_id
- notifications.read_at

---

# 26. Geospatial Data

The platform is fundamentally hyperlocal.

The PRD requires discovery at distances as small as approximately 50 meters
and distance-based filtering. Nazdikwala_PRD_Final(1).pdf

For the first implementation, vendors, addresses and jobs should store:

- latitude
- longitude

If geospatial querying becomes a bottleneck, introduce PostGIS as a deliberate
infrastructure decision.

Do not add PostGIS merely for the initial scaffold unless required by the
actual deployment environment.

---

# 27. Object Storage

PostgreSQL must store metadata and references only.

Object storage should contain:

- vendor images
- product images
- QR assets
- menu images
- job images
- promotional banners
- user profile images
- AI-processed catalog images

The database stores:

    storage_key
    URL/reference
    MIME type
    metadata

Binary files should not be stored directly inside PostgreSQL.

---

# 28. AI-Related Data

The PRD includes:

- AI Visual Search
- AI Studio for Vendors
- AI image enhancement
- demand/restock automation

The initial schema should avoid creating an unnecessarily complicated AI
platform.

Where AI processing requires persistence, use dedicated records such as:

    ai_processing_jobs

Fields:

- id
- user_id
- vendor_id
- source_asset_id
- output_asset_id
- operation
- status
- provider
- external_job_id
- metadata
- created_at
- updated_at

This should be introduced when the AI implementation begins.

---

# 29. Billing Baba Synchronization

Billing Baba integration should be isolated from the core catalog model.

Recommended records:

    integration_sync_runs

Fields:

- id
- vendor_integration_id
- sync_type
- status
- records_processed
- records_created
- records_updated
- records_failed
- started_at
- completed_at
- error_message

The core product/catalog tables remain the source of truth for Nazdikwala.

---

# 30. Migration Strategy

All schema changes must be implemented through Drizzle migrations.

Never manually modify production tables.

Development flow:

    schema change
        ↓
    Drizzle schema
        ↓
    generate migration
        ↓
    review migration
        ↓
    run migration locally
        ↓
    test
        ↓
    deploy migration
        ↓
    production

Migration files must be committed to Git.

---

# 31. Seed Data

Development seed data may include:

- categories
- per-department master catalogues (JSON + placeholder images, insert-if-missing by sku)
- ad products
- subscription plans
- development admin user

Production credentials and secrets must never be stored in seed files.

---

# 32. What Is Explicitly Out of Scope

The database does NOT include:

- Redis
- a separate chat database
- a separate backend for each application
- duplicated vendor databases for mobile/web
- MongoDB
- Firebase as the primary database
- object files stored directly in PostgreSQL
- a separate database for the admin panel

All applications use the same Fastify API and PostgreSQL database.

---

# 33. Implementation Rules

When implementing the schema:

1. Use Drizzle ORM.
2. Use PostgreSQL.
3. Keep tables grouped by domain.
4. Use UUID primary keys.
5. Use timestamps consistently.
6. Use numeric types for money.
7. Use enums for finite state values.
8. Add foreign keys.
9. Add unique constraints where business rules require uniqueness.
10. Add indexes based on access patterns.
11. Never store secrets in database records unless encrypted or explicitly required.
12. Never expose internal IDs unnecessarily through public APIs.
13. Keep financial transactions immutable.
14. Make provider webhook processing idempotent.
15. Keep order status transitions auditable.
16. Use transactions for multi-table financial operations.
17. Keep vendor mobile and vendor web as two clients of the same vendor data.
18. Do not duplicate business entities merely because they are displayed in
    different applications.

---

# 34. Schema Implementation Order

The database should be implemented in dependency order.

### Phase 1 — Foundation

- users
- user_devices
- user_addresses
- categories
- media_assets

### Phase 2 — Vendor

- vendors
- vendor_members
- vendor_payment_profiles
- vendor_integrations

### Phase 3 — Catalog

- master_products
- products
- inventory
- product_price_history
- services

### Phase 4 — Discovery

- favorites
- restock_requests

### Phase 5 — Orders

- carts
- cart_items
- orders
- order_items
- order_status_history

### Phase 6 — Payments

- payments
- payment_events
- refunds

### Phase 7 — Delivery

- delivery_partners
- deliveries
- delivery_status_history

### Phase 8 — Financial

- wallets
- wallet_transactions
- ledger_entries
- settlements

### Phase 9 — Promotions

- coupons
- coupon_redemptions

### Phase 10 — Advertising

- ad_products
- advertisements
- ad_wallets
- ad_wallet_transactions
- ad_events

### Phase 11 — Jobs & Bookings

- jobs
- job_applications
- service_bookings
- table_bookings

### Phase 12 — Trust & Communication

- reviews
- reports
- notifications
- notification_deliveries
- whatsapp_events

### Phase 13 — Subscriptions & Administration

- subscription_plans
- subscriptions
- audit_logs

---

# 35. Schema Status

This document defines the target database architecture.

A documented table does not necessarily mean that the table has already been
implemented.

Implementation status should be tracked separately from this architectural
document.

The source of product requirements remains:

    docs/PRD.md

The source of system architecture remains:

    docs/ARCHITECTURE.md

The source of API contracts remains:

    docs/API.md

The source of deployment configuration remains:

    docs/DEPLOYMENT.md