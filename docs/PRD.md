# Nazdikwala Product Requirements Document

## 1. Product definition

**Nazdikwala** is a hyperlocal "nearby life assistant" for discovering, contacting, and buying from businesses around the user right now. It unifies local retail, late-night needs, services, dining, local experiences, and entry-level jobs in a location-first marketplace.

The product serves a micro-radius as small as 50 metres. Its central promise is simple: users can answer “What is happening around me right now?” and act on it, while small businesses gain a practical digital storefront without the cost or complexity of conventional commerce platforms.

### Goals

- Make nearby shops, services, jobs, dining, and events easy to discover and trust.
- Give vendors a low-friction storefront, live availability, catalogue, order, and promotional tools.
- Support self-pickup, vendor delivery, and platform-partner delivery without forcing one fulfillment model.
- Keep financial responsibility explicit: platform-controlled payments and direct vendor UPI have different workflows and safeguards.
- Use WhatsApp-first operations to avoid building a heavy internal chat system.

### Non-goals and constraints

- Nazdikwala is not a public marketing website; its product surfaces are the customer mobile app, vendor mobile app, vendor web dashboard, and admin panel.
- The initial release does not attempt to launch all verticals simultaneously.
- Direct UPI/QR payments are not platform escrow and must not be presented as such.
- A buyer can hold items from multiple shops in the cart. Checkout creates one order per shop; this is not split fulfillment or combined settlement.

## 2. Users and product surfaces

| User | Need | Surface |
|---|---|---|
| Customer | Find nearby businesses, products, services, jobs, and experiences; place or request orders; track fulfillment | Flutter customer app (iOS/Android) |
| Vendor | Operate a storefront, catalogue, availability, orders, jobs, offers, and visibility | Flutter vendor app and Next.js vendor web |
| Delivery partner | Receive and fulfill platform-delivery work; manage earnings and COD float | Delivery workflow in the shared API and a future partner surface |
| Administrator | Verify vendors, moderate listings/reports, resolve disputes, operate campaigns and settlements | Next.js admin panel |

## 3. Core customer experience

### Discovery and search

- Use permissioned GPS location to show businesses within configurable micro-radii, beginning at 50 m.
- Support text search, category browse, Nazdikwala ID lookup, and QR scanning of a vendor's Nazdikwala code.
- Filters: distance (for example 100 m or 500 m), Open Now, Late Night, category, price, and rating.
- Categories include Shops, Food, Services, Jobs, and Events. The product must remain extensible for vertical-specific fields.
- Default search follows the **10-seller rule**: up to 3 saved favourites, up to 3 clearly labelled sponsored listings, and up to 3 nearby/top-rated organic listings, with remaining capacity reserved for an appropriate result or product UX. Expanded results require filters or Premium entitlement.
- Sponsored placement must never override basic relevance: ranking uses a blend of bid, proximity, and vendor rating; a maximum of three sponsored results is shown and each is labelled.

### Cart, order, and trust

- A customer can add vendor products to a cart or select a bookable service.
- Show item prices, discounts, delivery fees, taxes/service charges, platform fees where applicable, and the total before commitment.
- Provide product price-history views where data exists; price records must be attributable and time-stamped.
- Deep-link customer-to-vendor questions and post-purchase contact to WhatsApp rather than hosting a real-time internal chat system.
- Let customers report a vendor with standard reasons, including `fraud` and `fake_listing`.
- Let vendors report a customer they have chatted or transacted with (same reasons; admin moderation queue).
- Collect ratings and reviews after completed purchases, from the app or through an approved WhatsApp flow.

## 4. Vendor experience

### Storefront and status

- Vendors create and maintain a digital storefront with identity, contact, address, service area, categories, business hours, bank/UPI details, and fulfillment choices.
- Public profiles display verification status, completed-order count, live operating state, rating, and a unique Nazdikwala ID and printable QR code.
- The vendor can set `open`, `closed`, or `busy`, and separately opt into Late Night availability. Status changes affect discovery and order acceptance immediately.

### Catalogue and inventory

- Support three listing paths:
  1. **Master catalogue** for common Indian-market items by department (grocery, hardware, restaurant dishes, services, and similar): vendor selects a canonical SKU and sets local selling price. Suggested MRP is indicative only.
  2. **Billing Baba sync** for integrated vendors: inventory, price, and stock synchronize through a controlled integration.
  3. **Quick add** for custom categories and items (including food and services): photo, optional AI enhance, name, MRP, and selling price. The listing goes live immediately and is flagged (`needsReview`) for optional admin review. Admin may later promote it into the master catalogue. Deny/hide must not unpublish the vendor item. Onboarding does not wait on master-product-request approval.
- Products support out-of-stock toggles and bulk category availability changes.
- Out-of-stock items expose a customer restock request. Vendors see aggregate local demand; when restocked, opted-in requesters are notified.
- Future AI assistance may identify a product from a customer photo and improve vendor listing images. It is assistive only: vendors remain responsible for accuracy and rights to uploaded content.

### Orders, jobs, offers, and growth

- Receive order updates in the vendor app/web and through approved WhatsApp interactive templates.
- Post local jobs under ₹20,000/month (for example helpers, delivery staff, sales, warehouse work); applicants can apply or connect over WhatsApp.
- Create vendor-funded item discounts, store-wide codes, and time-bound clearance offers such as late-night happy hours.
- Buy advertising products: sponsored search, category boosts, local home-feed banners, and job boosts. Vendor reporting uses plain-language measures such as people reached, menu opens, and WhatsApp leads.

## 5. Fulfillment and order lifecycle

### Fulfillment modes

1. **Self pickup** - the customer reserves and collects at the shop.
2. **Vendor delivery** - the vendor dispatches through its own staff.
3. **Platform delivery** - Nazdikwala assigns a delivery partner or approved fleet integration.

The customer sees a consistent lifecycle: `initiated/requested -> confirmed -> packing -> out_for_delivery -> delivered`, with terminal `rejected`, `cancelled`, `expired`, `failed`, `refunded`, and `disputed` states as appropriate. State changes are auditable and notifications are idempotent.

### Payment-dependent state rules

| Flow | Intended vendors | Required sequence | Rejection/refund behaviour |
|---|---|---|---|
| Platform-controlled (Razorpay) | Premium, big-brand, or approved high-volume vendors | Pay -> accept -> fulfill | Gateway webhook marks payment captured. A rejection initiates a provider refund to the original payment method. |
| Direct P2P UPI/QR | Micro vendors and local service providers | Request -> accept -> customer pays -> dual confirmation -> fulfill | The platform does not hold funds. A vendor must accept before QR/UPI is revealed. |
| COD | Explicitly enabled vendors/delivery workflows | Request/accept -> fulfill -> collect | Track collector and cash-in-hand; suspend further delivery assignments after the configured float threshold until settlement. |

For direct P2P, a customer “I have paid” assertion and vendor “payment received” confirmation are distinct events. A conflict becomes `disputed`, starts a 15-minute resolution window, and then cancels if unresolved. Every unanswered order request expires after five minutes so customer funds are never trapped by an unresponsive shop.

## 6. Specialized verticals

- **Jobs:** geofenced, entry-level vacancies under ₹20,000/month; instant application and WhatsApp contact.
- **Urban services:** discovery and bookings for electricians, plumbers, tailors, cooks, labour, and similar local providers.
- **Late night:** a dedicated filter and availability boost for pharmacies, emergency repairs, food, grooming, and other post-midnight needs.
- **Dining and experiences:** restaurant menu previews and table bookings with transparent taxes and service charges; local event discovery/ticketing and venue/turf booking.

Each vertical must use common identity, location, trust, reporting, and notification primitives, while keeping vertical-specific policies (for example service slots or job applications) separate from retail order logic.

## 7. Payments, offers, settlements, and monetization

### Settlement principles

- In platform-controlled payments, item value, delivery fee, platform fee, tax, discount, and refund are recorded as separate immutable ledger entries. Vendor and delivery earnings accrue in virtual wallets and are settled through approved payout mechanisms on the configured cycle (for example daily, T+1, or T+2).
- In direct UPI, the vendor receives funds directly. Nazdikwala earns subscriptions, advertising, or SaaS fees, not an implicit order commission.
- Platform-funded coupons are valid only on platform-controlled payments; otherwise the platform cannot reliably reimburse the vendor. Vendor-funded discounts reduce that vendor's proceeds. Vendor- and admin-funded free-delivery campaigns state who bears the delivery cost.

### Monetization

- Customer Premium: expanded results, cross-city discovery, and deeper price history.
- Vendor SaaS: advanced catalogue, analytics, and visibility capabilities.
- Ads: fixed-price/manual campaigns first, then self-serve Ad Wallet, then bid/proximity/rating ranking. The Ad Wallet is prepaid platform revenue, separate from settlement wallets.
- Indicative PRD products: sponsored listing ₹99/day or ₹249/3 days; category boost ₹399/week or ₹999/month; local banner ₹500-₹1,000/day; job boost ₹149 for up to seven days or until filled. These are commercial defaults, not hard-coded API constants.

## 8. Communication and notifications

Priority is WhatsApp Business API for operational messages and interactive vendor actions, Firebase Cloud Messaging (FCM) for engagement and secondary reminders, then SMS for OTP or critical fallback. Templates cover order placed, confirmed, dispatched, delivered, review requests, and vendor accept/reject. All external callbacks require signature validation, idempotency, consent-aware recipient targeting, and a persisted delivery/audit record.

## 9. Rollout and success measures

| Phase | Scope | Exit evidence |
|---|---|---|
| 1 - Core hook | Hyperlocal retail, live/late-night discovery, catalogue, WhatsApp order routing | 50 m discovery produces usable local supply and reliably answered requests |
| 2 - Engagement | Jobs, Razorpay and direct UPI workflows, basic settlement and offers | Completed orders, safe payment state transitions, repeat usage |
| 3 - Expansion | Services, dining reservations, local experiences, self-serve growth tools | Vertical operations and support can scale without degrading core retail |

Primary metrics: active local supply, discovery-to-store-open rate, request/order conversion, vendor acceptance within five minutes, completion rate by fulfillment/payment type, repeat customers, report/dispute rate, delivery SLA, and vendor ad outcomes. Guardrails include no unlabelled ads, no platform-coupon use on direct UPI, auditability for money movement, and clear ownership of refunds.
