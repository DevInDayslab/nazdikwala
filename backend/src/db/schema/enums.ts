import { pgEnum } from "drizzle-orm/pg-core";

export const userRoleEnum = pgEnum("user_role", [
  "CUSTOMER",
  "VENDOR",
  "DELIVERY_PARTNER",
  "ADMIN",
]);

export const vendorKindEnum = pgEnum("vendor_kind", ["SHOP", "SERVICE_PROVIDER"]);

export const vendorVerificationStatusEnum = pgEnum("vendor_verification_status", [
  "PENDING",
  "VERIFIED",
  "REJECTED",
  "SUSPENDED",
]);

export const vendorOperationalStatusEnum = pgEnum("vendor_operational_status", [
  "OPEN",
  "CLOSED",
  "BUSY",
]);

export const paymentFlowEnum = pgEnum("payment_flow", [
  "RAZORPAY",
  "DIRECT_UPI",
  "COD",
]);

export const cartStatusEnum = pgEnum("cart_status", [
  "ACTIVE",
  "CONVERTED",
  "ABANDONED",
]);

export const orderPaymentModeEnum = pgEnum("order_payment_mode", [
  "RAZORPAY",
  "DIRECT_UPI",
  "COD",
]);

export const orderPaymentStatusEnum = pgEnum("order_payment_status", [
  "PENDING",
  "CAPTURED",
  "FAILED",
  "CUSTOMER_MARKED_PAID",
  "VENDOR_CONFIRMED",
  "VENDOR_PAYMENT_CONFIRMED",
  "REFUNDED",
  "DISPUTED",
]);

export const orderStatusEnum = pgEnum("order_status", [
  "INITIATED",
  "PENDING_VENDOR_ACCEPTANCE",
  "CONFIRMED",
  "PACKING",
  "OUT_FOR_DELIVERY",
  "DELIVERED",
  "CANCELLED",
  "REJECTED",
  "EXPIRED",
  "DISPUTED",
  "COMPLETED",
]);

export const fulfillmentTypeEnum = pgEnum("fulfillment_type", [
  "SELF_PICKUP",
  "VENDOR_DELIVERY",
  "PARTNER_DELIVERY",
]);

export const notificationTypeEnum = pgEnum("notification_type", [
  "ORDER_UPDATE",
  "RESTOCK",
  "PROMOTION",
  "JOB",
  "BOOKING",
  "SYSTEM",
]);

export const messageSenderRoleEnum = pgEnum("message_sender_role", [
  "CUSTOMER",
  "VENDOR",
  "SYSTEM",
]);

export const restockStatusEnum = pgEnum("restock_status", [
  "REQUESTED",
  "FULFILLED",
  "CANCELLED",
]);

export const couponFundingSourceEnum = pgEnum("coupon_funding_source", [
  "VENDOR",
  "PLATFORM",
]);

export const couponDiscountTypeEnum = pgEnum("coupon_discount_type", [
  "PERCENTAGE",
  "FIXED_AMOUNT",
  "FREE_DELIVERY",
]);

export const jobStatusEnum = pgEnum("job_status", [
  "ACTIVE",
  "PAUSED",
  "FILLED",
  "EXPIRED",
]);

export const tableBookingStatusEnum = pgEnum("table_booking_status", [
  "REQUESTED",
  "CONFIRMED",
  "CANCELLED",
  "COMPLETED",
  "NO_SHOW",
]);

export const jobApplicationStatusEnum = pgEnum("job_application_status", [
  "SUBMITTED",
  "VIEWED",
  "REJECTED",
  "ACCEPTED",
]);

export const reportReasonEnum = pgEnum("report_reason", [
  "fraud",
  "fake_listing",
  "poor_service",
  "wrong_items",
  "harassment",
  "other",
]);

export const reportStatusEnum = pgEnum("report_status", [
  "PENDING",
  "REVIEWING",
  "RESOLVED",
  "DISMISSED",
]);

export const serviceBookingStatusEnum = pgEnum("service_booking_status", [
  "REQUESTED",
  "CONFIRMED",
  "SCHEDULED",
  "CANCELLED",
  "COMPLETED",
  "NO_SHOW",
]);

export const adCampaignStatusEnum = pgEnum("ad_campaign_status", [
  "DRAFT",
  "PENDING",
  "ACTIVE",
  "PAUSED",
  "COMPLETED",
  "REJECTED",
]);

export const adTypeEnum = pgEnum("ad_type", [
  "SPONSORED_VENDOR",
  "SPONSORED_PRODUCT",
  "CATEGORY_BOOST",
  "JOB_BOOST",
  "HOMEPAGE_BANNER",
]);

export const adStatusEnum = pgEnum("ad_status", [
  "ACTIVE",
  "PAUSED",
  "INACTIVE",
]);

export const adEventTypeEnum = pgEnum("ad_event_type", [
  "IMPRESSION",
  "CLICK",
]);

export const localEventStatusEnum = pgEnum("local_event_status", [
  "DRAFT",
  "PUBLISHED",
  "CANCELLED",
  "COMPLETED",
]);

export const integrationProviderEnum = pgEnum("integration_provider", [
  "BILLING_BABA",
]);

export const integrationStatusEnum = pgEnum("integration_status", [
  "PENDING",
  "CONNECTED",
  "ERROR",
  "DISCONNECTED",
]);

export const integrationLinkHealthEnum = pgEnum("integration_link_health", [
  "ok",
  "degraded",
  "error",
]);

export const integrationEntityTypeEnum = pgEnum("integration_entity_type", [
  "PRODUCT_ITEM",
  "ORDER",
  "INVOICE_REF",
  "MEDIA_ASSET",
  "PARTY_CUSTOMER",
]);

export const integrationMappingStatusEnum = pgEnum("integration_mapping_status", [
  "PENDING",
  "ACTIVE",
  "UNMAPPED",
  "CONFLICT",
  "DISABLED",
  "ARCHIVED",
]);

export const integrationMatchMethodEnum = pgEnum("integration_match_method", [
  "BARCODE_EXACT",
  "SKU_EXACT",
  "PHONE_E164_EXACT",
  "MANUAL",
  "RECONCILE_CREATE_PEER",
  "REJECTED_AMBIGUOUS",
]);

export const integrationSyncRunTypeEnum = pgEnum("integration_sync_run_type", [
  "INITIAL_RECONCILE",
  "RECONNECT",
  "PRICE_POLICY_RECONCILE",
]);

export const integrationSyncRunStatusEnum = pgEnum("integration_sync_run_status", [
  "RUNNING",
  "COMPLETED",
  "FAILED",
]);

export const integrationReconcilePhaseEnum = pgEnum("integration_reconcile_phase", [
  "MATCH",
  "MEDIA",
  "PARTY",
]);

export const integrationEventApplyStatusEnum = pgEnum(
  "integration_event_apply_status",
  ["RECEIVED", "APPLIED", "SKIPPED_ECHO", "STALE_REVISION", "FAILED"],
);

export const integrationOutboundKindEnum = pgEnum("integration_outbound_kind", [
  "MOVEMENT_INTENT",
  "ORDER_WEBHOOK",
]);

export const integrationOutboundStatusEnum = pgEnum("integration_outbound_status", [
  "PENDING",
  "SENT",
  "FAILED",
  "PEER_NOT_READY",
]);

export const integrationReservationStatusEnum = pgEnum(
  "integration_reservation_status",
  ["ACTIVE", "RELEASED", "CONSUMED", "EXPIRED"],
);

export const deliveryPartnerVerificationStatusEnum = pgEnum(
  "delivery_partner_verification_status",
  ["PENDING", "VERIFIED", "REJECTED", "SUSPENDED"],
);

export const deliveryPartnerAvailabilityStatusEnum = pgEnum(
  "delivery_partner_availability_status",
  ["ONLINE", "OFFLINE", "SUSPENDED"],
);

export const deliveryStatusEnum = pgEnum("delivery_status", [
  "PENDING_ASSIGNMENT",
  "ASSIGNED",
  "ACCEPTED",
  "REJECTED",
  "PICKED_UP",
  "OUT_FOR_DELIVERY",
  "DELIVERED",
  "FAILED",
  "CANCELLED",
]);

export const deliveryTypeEnum = pgEnum("delivery_type", [
  "PLATFORM",
  "VENDOR",
]);

export const orderDisputeStatusEnum = pgEnum("order_dispute_status", [
  "OPEN",
  "RESOLVED",
  "CANCELLED",
]);

export const walletOwnerTypeEnum = pgEnum("wallet_owner_type", [
  "USER",
  "VENDOR",
  "DELIVERY_PARTNER",
]);

export const walletTypeEnum = pgEnum("wallet_type", [
  "CUSTOMER",
  "VENDOR",
  "DELIVERY_PARTNER",
  "AD",
]);

export const walletTransactionTypeEnum = pgEnum("wallet_transaction_type", [
  "CREDIT",
  "DEBIT",
  "ADJUSTMENT",
  "REFUND",
  "SETTLEMENT",
]);

export const ledgerAccountTypeEnum = pgEnum("ledger_account_type", [
  "PLATFORM",
  "VENDOR",
  "DELIVERY_PARTNER",
  "CUSTOMER",
]);

export const subscriptionBillingPeriodEnum = pgEnum(
  "subscription_billing_period",
  ["MONTHLY", "YEARLY"],
);

export const subscriptionStatusEnum = pgEnum("subscription_status", [
  "ACTIVE",
  "CANCELLED",
  "EXPIRED",
  "PENDING",
]);

export const settlementStatusEnum = pgEnum("settlement_status", [
  "PENDING",
  "PROCESSING",
  "COMPLETED",
  "FAILED",
]);

export const eventTicketStatusEnum = pgEnum("event_ticket_status", [
  "PENDING",
  "CONFIRMED",
  "CANCELLED",
  "USED",
  "REFUNDED",
]);

export const masterProductRequestStatusEnum = pgEnum(
  "master_product_request_status",
  ["PENDING", "APPROVED", "REJECTED"],
);

export const masterProductKindEnum = pgEnum("master_product_kind", [
  "product",
  "dish",
  "service",
]);
