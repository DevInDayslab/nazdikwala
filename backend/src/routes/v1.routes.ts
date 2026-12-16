import { imageSize } from "../http/image-variant.js";
import type { FastifyInstance } from "fastify";
import { z } from "zod";

import { authenticate, optionalAuthenticate } from "../middleware/authenticate.js";
import { requireCustomer } from "../middleware/customer-auth.js";
import {
  requireVendor,
  requireVendorOwnership,
} from "../middleware/vendor-auth.js";
import { requireDeliveryPartner } from "../middleware/delivery-auth.js";
import type { VendorAuthenticatedRequest } from "../middleware/vendor-auth.js";
import { validateBody, validateParams, validateQuery } from "../middleware/validate.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { badRequest, notFound } from "../utils/errors.js";
import { relocateSeedData } from "../db/relocate-vendors.js";
import { messagingHub } from "../realtime/messaging-hub.js";
import { presenceHub } from "../realtime/presence-hub.js";
import { vendorOpsHub } from "../realtime/vendor-ops-hub.js";
import { openSseStream } from "../realtime/sse.js";
import {
  addressBodySchema,
  addressIdParamsSchema,
  cartPutBodySchema,
  categoriesQuerySchema,
  couponValidateBodySchema,
  createOrderBodySchema,
  discoveryQuerySchema,
  feedQuerySchema,
  nazdikwalaIdParamsSchema,
  orderCancelBodySchema,
  orderIdParamsSchema,
  orderRejectBodySchema,
  orderAcceptBodySchema,
  orderStatusBodySchema,
  ordersListQuerySchema,
  otpRequestBodySchema,
  otpVerifyBodySchema,
  phoneCheckBodySchema,
  authLoginBodySchema,
  appleLoginBodySchema,
  googleLoginBodySchema,
  createVendorBodySchema,
  paginationQuerySchema,
  paymentConfirmationBodySchema,
  mediaUploadIntentBodySchema,
  mediaAssetParamsSchema,
  productCodeParamsSchema,
  productIdParamsSchema,
  productDetailQuerySchema,
  profileUpdateBodySchema,
  refreshBodySchema,
  reviewBodySchema,
  searchQuerySchema,
  vendorCatalogueQuerySchema,
  vendorCouponCreateBodySchema,
  vendorCouponStatusBodySchema,
  couponIdParamsSchema,
  vendorIdParamsSchema,
  vendorOperatingHoursBodySchema,
  vendorOrdersListQuerySchema,
  vendorOtpVerifyBodySchema,
  vendorOrderParamsSchema,
  vendorPaymentProfileBodySchema,
  vendorProductAvailabilityBodySchema,
  vendorProductCreateBodySchema,
  vendorProductInventoryBodySchema,
  vendorProductParamsSchema,
  vendorProductUpdateBodySchema,
  vendorCatalogSectionBodySchema,
  vendorCatalogSectionParamsSchema,
  vendorCatalogSectionReorderBodySchema,
  vendorCatalogSectionUpdateBodySchema,
  vendorDeliveryContactBodySchema,
  vendorDeliveryContactParamsSchema,
  vendorProductsQuerySchema,
  vendorRiderBodySchema,
  vendorServicesQuerySchema,
  vendorStatusBodySchema,
  updateVendorBodySchema,
  conversationIdParamsSchema,
  createConversationBodySchema,
  sendMessageBodySchema,
  jobsListQuerySchema,
  createJobBodySchema,
  jobIdParamsSchema,
  jobApplicationBodySchema,
  jobApplicationIdParamsSchema,
  jobApplicationStatusBodySchema,
  bookingIdParamsSchema,
  createTableBookingBodySchema,
  deviceRegisterBodySchema,
  reportCreateBodySchema,
  createStoryBodySchema,
  storyFeedQuerySchema,
  createPostBodySchema,
  postFeedQuerySchema,
  postIdParamsSchema,
  storyIdParamsSchema,
  serviceBookingCreateBodySchema,
  serviceBookingStatusBodySchema,
  tableBookingStatusBodySchema,
  adCampaignCreateBodySchema,
  adCampaignUpdateBodySchema,
  adCampaignIdParamsSchema,
  adPlacementQuerySchema,
  adTrackingQuerySchema,
  razorpayVerifyBodySchema,
  subscriptionVerifyBodySchema,
  appleSubscriptionVerifyBodySchema,
  walletTopUpBodySchema,
  walletTopUpVerifyBodySchema,
  adIdParamsSchema,
  bulkAvailabilityBodySchema,
  visualSearchBodySchema,
  deliveryAssignmentBodySchema,
  deliveryRejectBodySchema,
  deliveryFailBodySchema,
  deliveryProfileBodySchema,
  deliveryAvailabilityBodySchema,
  deliveryIdParamsSchema,
  orderDisputeBodySchema,
  orderRefundConfirmBodySchema,
  imageEnhanceBodySchema,
  masterProductsListQuerySchema,
  masterProductsSearchQuerySchema,
  vendorServiceCreateBodySchema,
  vendorServiceUpdateBodySchema,
  vendorServiceParamsSchema,
  eventIdParamsSchema,
  eventTicketCreateBodySchema,
  ticketIdParamsSchema,
  ticketScanBodySchema,
} from "../validators/index.js";
import {
  billingBabaConnectBodySchema,
  billingBabaDisconnectBodySchema,
  billingBabaLinkCompleteBodySchema,
  billingBabaLinkPreviewBodySchema,
  billingBabaReconnectBodySchema,
  billingBabaResyncBodySchema,
  billingBabaCredentialsRotateBodySchema,
  billingBabaPartnerPingBodySchema,
  catalogReconcileRunBodySchema,
  catalogImportBodySchema,
  catalogImportCandidatesQuerySchema,
  entityMappingIdParamsSchema,
  entityMappingPatchBodySchema,
  entityMappingsListQuerySchema,
} from "../validators/billing-baba-integration.js";
import {
  priceReconcileBodySchema,
  pricingSettingsPatchSchema,
  reservationCreateBodySchema,
} from "../validators/integration-sync.js";
import { verifyDevRelocateSecret } from "./admin.routes.js";
import {
  resolveDiscoveryRadius,
  SEARCH_LOCALITY_RADIUS_METERS,
} from "../services/discovery.service.js";

const paymentOrderBodySchema = z.object({ orderId: z.string().uuid() });
const notificationIdParamsSchema = z.object({
  notificationId: z.string().uuid(),
});

export async function registerV1Routes(app: FastifyInstance) {
  const services = app.services!;
  const repos = app.repos!;

  /** Feeds take a radius from the caller; only Premium may go past the free one. */
  const allowedRadius = async (userId: string | undefined, radius?: number) => {
    let isPremium = false;
    if (userId) {
      await services.subscription.syncEntitlement(userId);
      isPremium = (await repos.user.getById(userId))?.isPremium === true;
    }
    return resolveDiscoveryRadius({
      radiusMeters: radius ?? SEARCH_LOCALITY_RADIUS_METERS,
      isPremium,
    });
  };

  app.post(
    "/auth/login",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.auth.loginWithMsg91(body.access_token);
    },
  );

  app.post(
    "/auth/google",
    { preHandler: validateBody(googleLoginBodySchema) },
    async (request) => {
      const body = request.body as { idToken: string };
      return services.auth.loginWithGoogle(body.idToken);
    },
  );

  app.post(
    "/auth/apple",
    { preHandler: validateBody(appleLoginBodySchema) },
    async (request) => {
      const body = request.body as { idToken: string; name?: string };
      return services.auth.loginWithApple(body.idToken, body.name);
    },
  );

  app.post(
    "/auth/phone/check",
    { preHandler: validateBody(phoneCheckBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.checkPhoneForRole(body.phone, "CUSTOMER");
    },
  );

  app.post(
    "/auth/vendor/login",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.auth.loginVendorWithMsg91(body.access_token);
    },
  );

  app.post(
    "/auth/vendor/phone/check",
    { preHandler: validateBody(phoneCheckBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.checkPhoneForRole(body.phone, "VENDOR");
    },
  );

  app.post(
    "/auth/vendor/otp/request",
    { preHandler: validateBody(otpRequestBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.requestVendorOtp(body.phone);
    },
  );

  app.post(
    "/auth/vendor/otp/verify",
    { preHandler: validateBody(vendorOtpVerifyBodySchema) },
    async (request) => {
      const body = request.body as { phone: string; otp: string };
      return services.auth.verifyVendorOtp(body.phone, body.otp);
    },
  );

  app.post(
    "/auth/delivery/login",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.auth.loginDeliveryWithMsg91(body.access_token);
    },
  );

  app.post(
    "/auth/delivery/otp/request",
    { preHandler: validateBody(otpRequestBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.requestDeliveryOtp(body.phone);
    },
  );

  app.post(
    "/auth/delivery/otp/verify",
    { preHandler: validateBody(otpVerifyBodySchema) },
    async (request) => {
      const body = request.body as { phone: string; otp: string; name?: string };
      return services.auth.verifyDeliveryOtp(body.phone, body.otp, body.name);
    },
  );

  app.post(
    "/auth/otp/request",
    { preHandler: validateBody(otpRequestBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.requestOtp(body.phone);
    },
  );

  app.post(
    "/auth/otp/verify",
    { preHandler: validateBody(otpVerifyBodySchema) },
    async (request) => {
      const body = request.body as {
        phone: string;
        otp: string;
        name?: string;
      };
      return services.auth.verifyOtp(body.phone, body.otp, body.name);
    },
  );

  app.post(
    "/auth/refresh",
    { preHandler: validateBody(refreshBodySchema) },
    async (request) => {
      const body = request.body as { refreshToken: string };
      return services.auth.refresh(body.refreshToken);
    },
  );

  app.post(
    "/auth/logout",
    { preHandler: validateBody(refreshBodySchema) },
    async (request) => {
      const body = request.body as { refreshToken: string };
      return services.auth.logout(body.refreshToken);
    },
  );

  app.get("/me", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return services.auth.getMe(user.id);
  });

  app.get("/me/wallet", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return services.wallet.getWallet(user.id);
  });

  app.post(
    "/me/wallet/top-ups",
    { preHandler: [authenticate, validateBody(walletTopUpBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { amountMinor: number };
      return services.wallet.createTopUp(user.id, body.amountMinor);
    },
  );

  app.post(
    "/me/wallet/top-ups/verify",
    { preHandler: [authenticate, validateBody(walletTopUpVerifyBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        razorpayOrderId: string;
        razorpayPaymentId: string;
        razorpaySignature: string;
      };
      return services.wallet.verifyTopUp(user.id, body);
    },
  );

  app.get("/me/subscription", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return services.subscription.getMine(user.id);
  });

  app.get("/me/tickets", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return { data: await services.eventTickets.listMine(user.id) };
  });

  app.get(
    "/me/tickets/:ticketId",
    { preHandler: [authenticate, validateParams(ticketIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { ticketId } = request.params as { ticketId: string };
      return services.eventTickets.getMine(user.id, ticketId);
    },
  );

  app.post(
    "/me/tickets/:ticketId/cancel",
    { preHandler: [authenticate, validateParams(ticketIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { ticketId } = request.params as { ticketId: string };
      return services.eventTickets.cancel(user.id, ticketId);
    },
  );

  app.post(
    "/tickets/scan",
    { preHandler: [authenticate, requireVendor, validateBody(ticketScanBodySchema)] },
    async (request) => {
      const body = request.body as { payload: string };
      return services.eventTickets.scan(body.payload);
    },
  );

  app.post(
    "/me/tickets/verify",
    { preHandler: [authenticate, validateBody(walletTopUpVerifyBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        razorpayOrderId: string;
        razorpayPaymentId: string;
        razorpaySignature: string;
      };
      return services.eventTickets.verify(user.id, body);
    },
  );

  app.post(
    "/me/subscriptions",
    { preHandler: authenticate },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.subscription.start(user.id);
    },
  );

  app.post(
    "/me/subscriptions/verify",
    { preHandler: [authenticate, validateBody(subscriptionVerifyBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        razorpaySubscriptionId: string;
        razorpayPaymentId: string;
        razorpaySignature: string;
      };
      return services.subscription.verify(user.id, body);
    },
  );

  app.post(
    "/me/subscriptions/apple/verify",
    {
      preHandler: [authenticate, validateBody(appleSubscriptionVerifyBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { transactionId: string };
      return services.subscription.verifyApple(user.id, body.transactionId);
    },
  );

  app.post(
    "/me/subscriptions/pay-with-wallet",
    { preHandler: authenticate },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.subscription.payWithWallet(user.id, idempotencyKey);
    },
  );

  app.post(
    "/me/subscriptions/cancel",
    { preHandler: authenticate },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.subscription.cancel(user.id);
    },
  );

  app.get(
    "/vendors/me",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.getMyVendor(user.id);
    },
  );

  app.patch(
    "/vendors/me",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(updateVendorBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.updateMyVendor
      >[1];
      return services.vendor.updateMyVendor(user.id, body);
    },
  );

  app.delete(
    "/vendors/me",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.deleteMyAccount(user.id);
    },
  );

  app.patch(
    "/vendors/me/status",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { operationalStatus: "OPEN" | "CLOSED" | "BUSY" };
      return services.vendor.updateMyStatus(user.id, body.operationalStatus);
    },
  );

  app.put(
    "/vendors/me/operating-hours",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorOperatingHoursBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        operatingHours: Array<{
          dayOfWeek: number;
          opensAt: string;
          closesAt: string;
          isClosed: boolean;
        }>;
      };
      return services.vendor.replaceMyOperatingHours(
        user.id,
        body.operatingHours,
      );
    },
  );

  app.patch(
    "/vendors/me/payment-profile",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorPaymentProfileBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.updateMyPaymentProfile
      >[1];
      return services.vendor.updateMyPaymentProfile(user.id, body);
    },
  );

  app.get(
    "/vendors/me/dashboard",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.getDashboard(user.id);
    },
  );

  app.get(
    "/vendors/me/events",
    { preHandler: [authenticate, requireVendor] },
    async (request, reply) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      openSseStream(request, reply, {
        onSubscribe: (send) => vendorOpsHub.subscribeVendor(vendor.id, send),
      });
    },
  );

  app.get(
    "/vendors/me/coupons",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.listMyCoupons(user.id);
    },
  );

  app.post(
    "/vendors/me/coupons",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorCouponCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.createMyCoupon
      >[1];
      return services.vendor.createMyCoupon(user.id, body);
    },
  );

  app.patch(
    "/vendors/me/coupons/:couponId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(couponIdParamsSchema),
        validateBody(vendorCouponStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { couponId } = request.params as { couponId: string };
      const body = request.body as { isActive: boolean };
      return services.vendor.updateMyCouponStatus(
        user.id,
        couponId,
        body.isActive,
      );
    },
  );

  app.delete(
    "/vendors/me/coupons/:couponId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(couponIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { couponId } = request.params as { couponId: string };
      return services.vendor.deleteMyCoupon(user.id, couponId);
    },
  );

  app.get(
    "/vendors/me/products",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendorCatalog.listProducts(user.id);
    },
  );

  app.get(
    "/vendors/me/catalog-sections",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendorCatalog.listCatalogSections(user.id);
    },
  );

  app.post(
    "/vendors/me/catalog-sections",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorCatalogSectionBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { name: string; imageUrl?: string };
      return services.vendorCatalog.createCatalogSection(user.id, body);
    },
  );

  app.put(
    "/vendors/me/catalog-sections/order",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorCatalogSectionReorderBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { sectionIds: string[] };
      return services.vendorCatalog.reorderCatalogSections(
        user.id,
        body.sectionIds,
      );
    },
  );

  app.patch(
    "/vendors/me/catalog-sections/:sectionId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorCatalogSectionParamsSchema),
        validateBody(vendorCatalogSectionUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { sectionId } = request.params as { sectionId: string };
      const body = request.body as { name?: string; imageUrl?: string | null };
      return services.vendorCatalog.updateCatalogSection(
        user.id,
        sectionId,
        body,
      );
    },
  );

  app.delete(
    "/vendors/me/catalog-sections/:sectionId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorCatalogSectionParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { sectionId } = request.params as { sectionId: string };
      return services.vendorCatalog.deleteCatalogSection(user.id, sectionId);
    },
  );

  app.get(
    "/vendors/me/services",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendorCatalog.listServices(user.id);
    },
  );

  app.post(
    "/vendors/me/services",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorServiceCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendorCatalog.createService
      >[1];
      return services.vendorCatalog.createService(user.id, body);
    },
  );

  app.patch(
    "/vendors/me/services/:serviceId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorServiceParamsSchema),
        validateBody(vendorServiceUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { serviceId } = request.params as { serviceId: string };
      const body = request.body as Parameters<
        typeof services.vendorCatalog.updateService
      >[2];
      return services.vendorCatalog.updateService(user.id, serviceId, body);
    },
  );

  app.post(
    "/vendors/me/products",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorProductCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendorCatalog.createProduct
      >[1];
      return services.vendorCatalog.createProduct(user.id, body);
    },
  );

  app.patch(
    "/vendors/me/products/:productId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
        validateBody(vendorProductUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const body = request.body as Parameters<
        typeof services.vendorCatalog.updateProduct
      >[2];
      return services.vendorCatalog.updateProduct(user.id, productId, body);
    },
  );

  app.patch(
    "/vendors/me/products/:productId/availability",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
        validateBody(vendorProductAvailabilityBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const body = request.body as { isAvailable: boolean };
      return services.vendorCatalog.updateAvailability(
        user.id,
        productId,
        body.isAvailable,
      );
    },
  );

  app.patch(
    "/vendors/me/products/:productId/inventory",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
        validateBody(vendorProductInventoryBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const body = request.body as Parameters<
        typeof services.vendorCatalog.updateInventory
      >[2];
      return services.vendorCatalog.updateInventory(user.id, productId, body);
    },
  );

  app.delete(
    "/vendors/me/products/:productId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      return services.vendorCatalog.deleteProduct(user.id, productId);
    },
  );

  app.get(
    "/vendors/me/delivery-contacts",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.vendor.listDeliveryContacts(user.id) };
    },
  );

  app.post(
    "/vendors/me/delivery-contacts",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorDeliveryContactBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { name: string; phone: string };
      return services.vendor.createDeliveryContact(user.id, body);
    },
  );

  app.delete(
    "/vendors/me/delivery-contacts/:contactId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorDeliveryContactParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { contactId } = request.params as { contactId: string };
      return services.vendor.deleteDeliveryContact(user.id, contactId);
    },
  );

  app.patch(
    "/vendors/me/delivery-contacts/:contactId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorDeliveryContactParamsSchema),
        validateBody(vendorDeliveryContactBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { contactId } = request.params as { contactId: string };
      const body = request.body as { name: string; phone: string };
      return services.vendor.updateDeliveryContact(user.id, contactId, body);
    },
  );

  app.get(
    "/vendors/me/orders",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateQuery(vendorOrdersListQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as {
        status: "pending" | "active" | "completed" | "all";
        limit: number;
      };
      return {
        data: await services.order.listOrdersForVendor(
          user.id,
          query.status,
          query.limit,
        ),
      };
    },
  );

  app.get(
    "/vendors/me/orders/:orderId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(orderIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { orderId } = request.params as { orderId: string };
      return services.order.getOrder(user.id, orderId, {
        vendorId: vendor.id,
      });
    },
  );

  app.patch(
    "/vendors/me/orders/:orderId/rider",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(orderIdParamsSchema),
        validateBody(vendorRiderBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { riderName: string; riderPhone: string };
      return services.order.assignRider(
        vendor.id,
        orderId,
        user.id,
        body.riderName,
        body.riderPhone,
      );
    },
  );

  app.post(
    "/vendors/me/orders/:orderId/delivery-assignment",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(orderIdParamsSchema),
        validateBody(deliveryAssignmentBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { partnerId?: string };
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.delivery.assignOrder(
        user.id,
        orderId,
        body.partnerId,
        idempotencyKey,
      );
    },
  );

  app.post(
    "/vendors",
    { preHandler: [authenticate, validateBody(createVendorBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.createVendor
      >[1];
      return services.vendor.createVendor(user.id, body);
    },
  );

  app.patch(
    "/me",
    { preHandler: [authenticate, requireCustomer, validateBody(profileUpdateBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.profile.updateProfile
      >[1];
      return services.profile.updateProfile(user.id, body);
    },
  );

  app.delete(
    "/me",
    { preHandler: [authenticate, requireCustomer] },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      await services.profile.deleteAccount(user.id);
      return reply.status(204).send();
    },
  );

  app.get("/me/addresses", { preHandler: [authenticate, requireCustomer] }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return { data: await services.profile.listAddresses(user.id) };
  });

  app.post(
    "/me/addresses",
    { preHandler: [authenticate, requireCustomer, validateBody(addressBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.profile.createAddress
      >[1];
      return services.profile.createAddress(user.id, body);
    },
  );

  app.patch(
    "/me/addresses/:addressId",
    {
      preHandler: [
        authenticate,
        requireCustomer,
        validateParams(addressIdParamsSchema),
        validateBody(addressBodySchema.partial()),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { addressId } = request.params as { addressId: string };
      const body = request.body as Parameters<
        typeof services.profile.updateAddress
      >[2];
      return services.profile.updateAddress(user.id, addressId, body);
    },
  );

  app.delete(
    "/me/addresses/:addressId",
    {
      preHandler: [authenticate, requireCustomer, validateParams(addressIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { addressId } = request.params as { addressId: string };
      return services.profile.deleteAddress(user.id, addressId);
    },
  );

  app.get("/me/favorites", { preHandler: [authenticate, requireCustomer] }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return { data: await services.profile.listFavorites(user.id) };
  });

  app.post(
    "/me/favorites/:vendorId",
    { preHandler: [authenticate, requireCustomer, validateParams(vendorIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId } = request.params as { vendorId: string };
      return services.profile.addFavorite(user.id, vendorId);
    },
  );

  app.delete(
    "/me/favorites/:vendorId",
    { preHandler: [authenticate, requireCustomer, validateParams(vendorIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId } = request.params as { vendorId: string };
      return services.profile.removeFavorite(user.id, vendorId);
    },
  );

  app.get(
    "/feed",
    { preHandler: [optionalAuthenticate, validateQuery(feedQuerySchema)] },
    async (request) => {
      const query = request.query as Parameters<
        typeof services.feed.feed
      >[0];
      const user = (request as AuthenticatedRequest).user;
      return services.feed.feed({ ...query, userId: user?.id });
    },
  );

  app.get(
    "/discovery",
    {
      preHandler: [optionalAuthenticate, validateQuery(discoveryQuerySchema)],
    },
    async (request) => {
      const query = request.query as Parameters<
        typeof services.discovery.discover
      >[0];
      const user = (request as AuthenticatedRequest).user;
      return services.discovery.discover({
        ...query,
        userId: user?.id,
      });
    },
  );

  app.get(
    "/discovery/trending",
    {
      preHandler: [optionalAuthenticate, validateQuery(discoveryQuerySchema)],
    },
    async (request) => {
      const query = request.query as {
        lat: number;
        lng: number;
        radiusMeters: number;
      };
      const user = (request as Partial<AuthenticatedRequest>).user;
      return services.discovery.trending({
        ...query,
        radiusMeters: await allowedRadius(user?.id, query.radiusMeters),
      });
    },
  );

  app.get(
    "/categories",
    { preHandler: validateQuery(categoriesQuerySchema) },
    async (request) => {
      const query = request.query as { vendorKind?: "SHOP" | "SERVICE_PROVIDER" };
      return { data: await services.discovery.listCategories(query.vendorKind) };
    },
  );

  app.get(
    "/vendors/me/reviews",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = await services.vendor.getMyVendor(user.id);
      const query = request.query as { limit?: string; before?: string };
      return services.order.listVendorReviews(vendor.id, {
        limit: query.limit ? Number(query.limit) : undefined,
        before: query.before,
      });
    },
  );

  app.get(
    "/vendors/:vendorId/reviews",
    { preHandler: validateParams(vendorIdParamsSchema) },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as { limit?: string; before?: string };
      return services.order.listVendorReviews(vendorId, {
        limit: query.limit ? Number(query.limit) : undefined,
        before: query.before,
      });
    },
  );

  app.get(
    "/vendors/:vendorId",
    { preHandler: validateParams(vendorIdParamsSchema) },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as { lat?: string; lng?: string };
      return services.discovery.getVendor(
        vendorId,
        query.lat ? Number(query.lat) : undefined,
        query.lng ? Number(query.lng) : undefined,
      );
    },
  );

  app.get(
    "/vendors/by-code/:nazdikwalaId",
    { preHandler: validateParams(nazdikwalaIdParamsSchema) },
    async (request) => {
      const { nazdikwalaId } = request.params as { nazdikwalaId: string };
      const query = request.query as { lat?: string; lng?: string };
      return services.discovery.getVendorByCode(
        nazdikwalaId,
        query.lat ? Number(query.lat) : undefined,
        query.lng ? Number(query.lng) : undefined,
      );
    },
  );

  app.get(
    "/vendors/:vendorId/posts",
    {
      preHandler: [optionalAuthenticate, validateParams(vendorIdParamsSchema)],
    },
    async (request) => {
      const user = (request as Partial<AuthenticatedRequest>).user;
      const { vendorId } = request.params as { vendorId: string };
      return { data: await services.post.listForShop(vendorId, user?.id) };
    },
  );

  app.get(
    "/vendors/:vendorId/storefront",
    { preHandler: validateParams(vendorIdParamsSchema) },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as { lat?: string; lng?: string };
      return services.catalog.getStorefront(
        vendorId,
        query.lat ? Number(query.lat) : undefined,
        query.lng ? Number(query.lng) : undefined,
      );
    },
  );

  app.get(
    "/vendors/:vendorId/catalogue",
    {
      preHandler: [
        validateParams(vendorIdParamsSchema),
        validateQuery(vendorCatalogueQuerySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as {
        limit: number;
        cursor?: string;
        sectionId?: string;
      };
      return services.catalog.getCatalogue(vendorId, query);
    },
  );

  app.get(
    "/vendors/:vendorId/services",
    {
      preHandler: [
        validateParams(vendorIdParamsSchema),
        validateQuery(vendorServicesQuerySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as {
        limit: number;
        cursor?: string;
        sectionId?: string;
      };
      return services.catalog.getVendorServices(vendorId, query);
    },
  );

  app.get(
    "/vendors/:vendorId/products",
    {
      preHandler: [
        validateParams(vendorIdParamsSchema),
        validateQuery(vendorProductsQuerySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as { limit?: number };
      return {
        data: await services.discovery.getVendorProducts(vendorId, query.limit),
      };
    },
  );

  app.get(
    "/products/by-code/:code",
    { preHandler: validateParams(productCodeParamsSchema) },
    async (request) => {
      const { code } = request.params as { code: string };
      return services.product.getProductIdByShortCode(code);
    },
  );

  app.get(
    "/products/:productId",
    {
      preHandler: [
        optionalAuthenticate,
        validateParams(productIdParamsSchema),
        validateQuery(productDetailQuerySchema),
      ],
    },
    async (request) => {
      const { productId } = request.params as { productId: string };
      const query = request.query as {
        lat?: number;
        lng?: number;
        radiusMeters?: number;
      };
      const user = (request as AuthenticatedRequest).user;
      return services.product.getProduct(productId, {
        userId: user?.id,
        lat: query.lat,
        lng: query.lng,
        radiusMeters: query.radiusMeters,
      });
    },
  );

  app.post(
    "/products/:productId/restock-requests",
    {
      preHandler: [authenticate, validateParams(productIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const product = await repos.product.findById(productId);
      if (!product) throw notFound("Product not found");

      const already = await repos.catalog.listRestockRequesters(productId);
      if (
        already.some(
          (row) => row.userId === user.id && row.status === "REQUESTED",
        )
      ) {
        return { success: true, alreadyRequested: true };
      }

      await app.db!.insert(app.schema!.restockRequests).values({
        userId: user.id,
        vendorId: product.vendorId,
        productId,
      });

      // ponytail: notifies per request; aggregate demand query is future work
      const vendor = await app.repos!.vendor.findById(product.vendorId);
      if (vendor?.ownerUserId) {
        await services.notificationDispatch.notify({
          userId: vendor.ownerUserId,
          type: "RESTOCK",
          title: "Customer wants this item back",
          body: `A customer has requested restock for "${product.name}". Check your catalogue.`,
          data: { productId, vendorId: vendor.id, event: "restock_requested" },
        });
      }
      if (services.whatsapp && vendor?.whatsappNumber) {
        await services.whatsapp
          .sendTextMessage({
            to: vendor.whatsappNumber,
            text: `📦 A customer wants "${product.name}" back in stock. Log in to Nazdikwala to update availability.`,
            vendorId: vendor.id,
            eventType: "restock_requested_vendor",
          })
          .catch(() => {});
      }

      return { success: true };
    },
  );

  app.get(
    "/search",
    { preHandler: validateQuery(searchQuerySchema) },
    async (request) => {
      const query = request.query as {
        q: string;
        limit: number;
        lat?: number;
        lng?: number;
      };
      return {
        data: await services.discovery.search(
          query.q,
          query.limit,
          query.lat,
          query.lng,
        ),
      };
    },
  );

  app.get("/cart", { preHandler: [authenticate, requireCustomer] }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    const cart = await services.cart.getCart(user.id);
    return cart ?? { items: [], subtotalMinor: 0, itemCount: 0 };
  });

  app.put(
    "/cart",
    { preHandler: [authenticate, requireCustomer, validateBody(cartPutBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        vendorId: string;
        items: Array<{ productId: string; quantity: number }>;
      };
      return services.cart.replaceCart(user.id, body.vendorId, body.items);
    },
  );

  app.get(
    "/orders",
    {
      preHandler: [authenticate, requireCustomer, validateQuery(ordersListQuerySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as {
        status: "active" | "past" | "all";
        limit: number;
      };
      return {
        data: await services.order.listOrders(
          user.id,
          query.status,
          query.limit,
        ),
      };
    },
  );

  app.post(
    "/orders",
    { preHandler: [authenticate, requireCustomer, validateBody(createOrderBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.order.createOrder
      >[1];
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.order.createOrder(user.id, body, idempotencyKey);
    },
  );

  app.get(
    "/orders/:orderId",
    {
      preHandler: [authenticate, validateParams(orderIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      return services.order.getOrder(user.id, orderId);
    },
  );

  app.post(
    "/orders/:orderId/disputes",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(orderDisputeBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { reason: string };
      return services.order.createDispute(user.id, orderId, body.reason);
    },
  );

  app.get(
    "/orders/:orderId/refunds",
    {
      preHandler: [authenticate, validateParams(orderIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      return services.order.listRefunds(user.id, orderId);
    },
  );

  app.post(
    "/orders/:orderId/refunds/confirm",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(orderRefundConfirmBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { notes?: string };
      return services.order.confirmVendorHandledRefund(
        user.id,
        orderId,
        body.notes,
      );
    },
  );

  app.post(
    "/orders/:orderId/cancel",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(orderCancelBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { reason?: string };
      return services.order.cancelOrder(user.id, orderId, body.reason);
    },
  );

  app.post(
    "/orders/:orderId/payment-confirmations",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(paymentConfirmationBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as {
        role: "customer" | "vendor";
        vendorId?: string;
        screenshotAssetId?: string | null;
        outcome?: "received" | "denied";
        reason?: string;
      };

      if (body.role === "vendor" && body.outcome === "denied") {
        if (!body.vendorId) {
          throw badRequest("vendorId is required when denying payment");
        }
        return services.order.denyPayment(
          user.id,
          orderId,
          body.vendorId,
          body.reason,
        );
      }

      return services.order.confirmPayment(
        user.id,
        orderId,
        body.role,
        body.vendorId,
        body.screenshotAssetId,
      );
    },
  );

  app.post(
    "/media/upload-intents",
    {
      preHandler: [authenticate, validateBody(mediaUploadIntentBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        purpose:
          | "payment_screenshot"
          | "product_image"
          | "profile_image"
          | "vendor_banner"
          | "visual_search"
          | "upi_qr"
          | "listing_image"
          | "story_video"
          | "generic";
        contentType: string;
        byteSize?: number;
      };
      return services.media.createUploadIntent(user.id, body);
    },
  );

  app.put(
    "/media/:assetId/content",
    {
      // Story clips are bigger than photos.
      bodyLimit: 32 * 1024 * 1024,
      preHandler: [authenticate, validateParams(mediaAssetParamsSchema)],
    },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      const { assetId } = request.params as { assetId: string };
      const contentType = request.headers["content-type"];
      const raw = request.body;
      let buffer: Buffer;
      if (Buffer.isBuffer(raw)) {
        buffer = raw;
      } else if (typeof raw === "string") {
        buffer = Buffer.from(raw);
      } else if (raw instanceof Uint8Array) {
        buffer = Buffer.from(raw);
      } else {
        throw badRequest("Expected raw binary upload body");
      }
      const asset = await services.media.uploadContent(
        user.id,
        assetId,
        buffer,
        typeof contentType === "string" ? contentType.split(";")[0]?.trim() : undefined,
      );
      return reply.send(asset);
    },
  );

  app.get(
    "/media/:assetId",
    {
      preHandler: [authenticate, validateParams(mediaAssetParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { assetId } = request.params as { assetId: string };
      const vendorId =
        typeof request.query === "object" &&
        request.query &&
        "vendorId" in request.query
          ? String((request.query as { vendorId?: string }).vendorId ?? "")
          : undefined;
      return services.media.getAsset(
        user.id,
        assetId,
        vendorId ? { vendorId } : undefined,
      );
    },
  );

  app.get(
    "/media/:assetId/content",
    {
      preHandler: [
        optionalAuthenticate,
        validateParams(mediaAssetParamsSchema),
      ],
    },
    async (request, reply) => {
      const user = (request as Partial<AuthenticatedRequest>).user;
      const { assetId } = request.params as { assetId: string };
      const vendorId =
        typeof request.query === "object" &&
        request.query &&
        "vendorId" in request.query
          ? String((request.query as { vendorId?: string }).vendorId ?? "") ||
            undefined
          : undefined;
      const content = await services.media.readContent(
        user?.id,
        assetId,
        vendorId,
        user?.role,
        imageSize((request.query as { w?: string }).w),
      );
      reply
        .header("Content-Type", content.mimeType)
        .header("Cache-Control", "private, max-age=86400");
      // iOS only plays a video if the server answers byte-range requests.
      if (content.mimeType.startsWith("video/")) {
        const total = content.bytes.byteLength;
        reply.header("Accept-Ranges", "bytes");
        const match = /^bytes=(\d*)-(\d*)$/.exec(
          String(request.headers.range ?? ""),
        );
        if (match && (match[1] || match[2])) {
          const start = match[1] ? Number(match[1]) : total - Number(match[2]);
          const end = match[1] && match[2] ? Number(match[2]) : total - 1;
          if (start < 0 || start >= total || end < start) {
            return reply
              .code(416)
              .header("Content-Range", `bytes */${total}`)
              .send();
          }
          const last = Math.min(end, total - 1);
          return reply
            .code(206)
            .header("Content-Range", `bytes ${start}-${last}/${total}`)
            .header("Content-Length", last - start + 1)
            .send(content.bytes.subarray(start, last + 1));
        }
      }
      return reply.send(content.bytes);
    },
  );

  app.delete(
    "/media/:assetId",
    {
      preHandler: [authenticate, validateParams(mediaAssetParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { assetId } = request.params as { assetId: string };
      return services.media.deleteAsset(user.id, assetId, user.role);
    },
  );

  app.get(
    "/vendors/:vendorId/orders/:orderId",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      return services.order.getOrder(user.id, orderId, { vendorId });
    },
  );

  app.post(
    "/vendors/:vendorId/orders/:orderId/accept",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
        validateBody(orderAcceptBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      const body = (request.body ?? {}) as { deliveryFeeMinor?: number };
      return services.order.acceptOrder(vendorId, orderId, user.id, {
        deliveryFeeMinor: body.deliveryFeeMinor,
      });
    },
  );

  app.post(
    "/vendors/:vendorId/orders/:orderId/reject",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
        validateBody(orderRejectBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      const body = request.body as { reason?: string };
      return services.order.rejectOrder(
        vendorId,
        orderId,
        body.reason,
        user.id,
      );
    },
  );

  app.post(
    "/vendors/:vendorId/orders/:orderId/status",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
        validateBody(orderStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      const body = request.body as {
        toStatus: "PACKING" | "OUT_FOR_DELIVERY" | "DELIVERED" | "COMPLETED";
      };
      return services.order.updateOrderStatus(
        vendorId,
        orderId,
        body.toStatus,
        user.id,
      );
    },
  );

  app.post(
    "/orders/:orderId/reviews",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(reviewBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { rating: number; comment?: string };
      return services.order.createReview(
        user.id,
        orderId,
        body.rating,
        body.comment,
      );
    },
  );

  app.post(
    "/coupons/validate",
    { preHandler: [authenticate, validateBody(couponValidateBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        code: string;
        vendorId: string;
        subtotalMinor: number;
        deliveryFeeMinor?: number;
        paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
      };
      return services.coupon.validate({
        userId: user.id,
        ...body,
      });
    },
  );

  app.post(
    "/payments/razorpay/orders",
    {
      preHandler: [authenticate, validateBody(paymentOrderBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { orderId: string };
      return services.payment.createRazorpayOrder(user.id, body.orderId);
    },
  );

  app.post(
    "/payments/razorpay/verify",
    {
      preHandler: [authenticate, validateBody(razorpayVerifyBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        orderId: string;
        razorpayOrderId: string;
        razorpayPaymentId: string;
        razorpaySignature?: string;
      };
      return services.payment.verifyRazorpayPayment(user.id, body);
    },
  );

  app.post(
    "/payments/direct-upi/instructions",
    {
      preHandler: [authenticate, validateBody(paymentOrderBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { orderId: string };
      return services.payment.getDirectUpiInstructions(user.id, body.orderId);
    },
  );

  app.get(
    "/conversations",
    { preHandler: [authenticate] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { include } = request.query as { include?: string };
      return { data: await services.messaging.listForCustomer(user.id, include === "p2p") };
    },
  );

  app.get(
    "/conversations/events",
    { preHandler: [authenticate] },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      openSseStream(request, reply, {
        onSubscribe: (send) =>
          messagingHub.subscribeCustomer(user.id, send),
        onConnect: () => presenceHub.connectCustomer(user.id),
      });
    },
  );

  app.post(
    "/conversations",
    {
      preHandler: [authenticate, validateBody(createConversationBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { vendorId?: string; orderId?: string };
      return services.messaging.getOrCreateConversation(user.id, body);
    },
  );

  app.get(
    "/conversations/:conversationId",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.getConversationForCustomer(
        user.id,
        conversationId,
      );
    },
  );

  app.get(
    "/conversations/:conversationId/messages",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return {
        data: await services.messaging.listMessagesAsCustomer(
          user.id,
          conversationId,
        ),
      };
    },
  );

  app.post(
    "/conversations/:conversationId/messages",
    {
      preHandler: [
        authenticate,
        validateParams(conversationIdParamsSchema),
        validateBody(sendMessageBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      const body = request.body as { body?: string; mediaAssetId?: string };
      return services.messaging.sendMessageAsCustomer(
        user.id,
        conversationId,
        body,
      );
    },
  );

  app.post(
    "/conversations/:conversationId/read",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.markReadAsCustomer(user.id, conversationId);
    },
  );

  app.get(
    "/conversations/:conversationId/events",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      await services.messaging.assertCustomerAccess(user.id, conversationId);
      const streamKey = (await services.messaging.streamKey(conversationId, user.id));
      openSseStream(request, reply, {
        onSubscribe: (send) =>
          messagingHub.subscribeConversation(streamKey, send),
        onConnect: () => presenceHub.connectCustomer(user.id),
      });
    },
  );

  app.get(
    "/vendors/me/conversations",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      return { data: await services.messaging.listForVendor(vendor.id) };
    },
  );

  app.get(
    "/vendors/me/conversations/events",
    { preHandler: [authenticate, requireVendor] },
    async (request, reply) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      openSseStream(request, reply, {
        onSubscribe: (send) => messagingHub.subscribeVendor(vendor.id, send),
        onConnect: () => presenceHub.connectVendor(vendor.id),
      });
    },
  );

  app.get(
    "/vendors/me/conversations/:conversationId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.getConversationForVendor(
        vendor.id,
        conversationId,
      );
    },
  );

  app.get(
    "/vendors/me/conversations/:conversationId/messages",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return {
        data: await services.messaging.listMessagesAsVendor(
          vendor.id,
          conversationId,
        ),
      };
    },
  );

  app.post(
    "/vendors/me/conversations/:conversationId/messages",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
        validateBody(sendMessageBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      const body = request.body as { body?: string; mediaAssetId?: string };
      return services.messaging.sendMessageAsVendor(
        user.id,
        vendor.id,
        conversationId,
        body,
      );
    },
  );

  app.post(
    "/conversations/:conversationId/block",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.blockAsCustomer(user.id, conversationId);
    },
  );

  app.post(
    "/vendors/me/conversations/:conversationId/block",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.blockAsVendor(
        user.id,
        vendor.id,
        conversationId,
      );
    },
  );

  app.post(
    "/vendors/me/conversations/:conversationId/read",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.markReadAsVendor(vendor.id, conversationId);
    },
  );

  app.get(
    "/vendors/me/conversations/:conversationId/events",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request, reply) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      await services.messaging.assertVendorAccess(vendor.id, conversationId);
      openSseStream(request, reply, {
        onSubscribe: (send) =>
          messagingHub.subscribeConversation(conversationId, send),
        onConnect: () => presenceHub.connectVendor(vendor.id),
      });
    },
  );

  app.get(
    "/notifications",
    { preHandler: [authenticate, validateQuery(paginationQuerySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.notification.list(user.id) };
    },
  );

  app.post(
    "/notifications/:notificationId/read",
    {
      preHandler: [
        authenticate,
        validateParams(notificationIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { notificationId } = request.params as { notificationId: string };
      return services.notification.markRead(user.id, notificationId);
    },
  );

  app.post(
    "/notifications/read-all",
    { preHandler: [authenticate] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.notification.markAllRead(user.id);
    },
  );

  app.delete(
    "/notifications",
    { preHandler: [authenticate] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.notification.clearInbox(user.id);
    },
  );

  app.get("/jobs", async (request) => {
    const query = jobsListQuerySchema.parse(request.query ?? {});
    const data = await services.verticals.listJobs({
      lat: query.lat,
      lng: query.lng,
      radiusMeters: query.radiusMeters,
      limit: query.limit,
    });
    return { data };
  });

  app.get(
    "/jobs/:jobId",
    { preHandler: [optionalAuthenticate, validateParams(jobIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { jobId } = request.params as { jobId: string };
      return services.verticals.getJob(jobId, user?.id);
    },
  );

  app.post(
    "/jobs/:jobId/applications",
    {
      preHandler: [
        authenticate,
        validateParams(jobIdParamsSchema),
        validateBody(jobApplicationBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { jobId } = request.params as { jobId: string };
      const body = request.body as { message?: string };
      return services.verticals.applyToJob(user.id, jobId, body);
    },
  );

  app.post(
    "/table-bookings",
    {
      preHandler: [
        authenticate,
        requireCustomer,
        validateBody(createTableBookingBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.verticals.createTableBooking
      >[1];
      return services.verticals.createTableBooking(user.id, body);
    },
  );

  app.get(
    "/table-bookings",
    { preHandler: [authenticate, requireCustomer] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return {
        data: await services.verticals.listCustomerTableBookings(user.id),
      };
    },
  );

  app.patch(
    "/table-bookings/:bookingId/status",
    {
      preHandler: [
        authenticate,
        requireCustomer,
        validateParams(bookingIdParamsSchema),
        validateBody(
          z.object({
            status: z.literal("CANCELLED"),
          }),
        ),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { bookingId } = request.params as { bookingId: string };
      return services.verticals.cancelCustomerTableBooking(user.id, bookingId);
    },
  );

  app.get(
    "/stories",
    {
      preHandler: [optionalAuthenticate, validateQuery(storyFeedQuerySchema)],
    },
    async (request) => {
      const { following, ...query } = request.query as {
        following?: "true" | "false";
        lat?: number;
        lng?: number;
        radiusMeters?: number;
      };
      const user = (request as Partial<AuthenticatedRequest>).user;
      return {
        data: await services.story.feed({
          ...query,
          radiusMeters: await allowedRadius(user?.id, query.radiusMeters),
          following: following === "true",
          userId: user?.id,
        }),
      };
    },
  );

  app.get(
    "/vendors/me/stories",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.story.listOwn(user.id) };
    },
  );

  app.post(
    "/vendors/me/stories",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(createStoryBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.story.create(
        user.id,
        request.body as Parameters<typeof services.story.create>[1],
      );
    },
  );

  app.delete(
    "/vendors/me/stories/:storyId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(storyIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { storyId } = request.params as { storyId: string };
      return services.story.delete(user.id, storyId);
    },
  );

  app.get(
    "/posts",
    {
      preHandler: [optionalAuthenticate, validateQuery(postFeedQuerySchema)],
    },
    async (request) => {
      const user = (request as Partial<AuthenticatedRequest>).user;
      const query = request.query as Parameters<typeof services.post.feed>[0];
      return {
        data: await services.post.feed({
          ...query,
          radiusMeters: await allowedRadius(user?.id, query.radiusMeters),
          userId: user?.id,
        }),
      };
    },
  );

  app.get(
    "/posts/liked",
    { preHandler: [authenticate] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.post.listLiked(user.id) };
    },
  );

  app.get(
    "/posts/:postId",
    {
      preHandler: [optionalAuthenticate, validateParams(postIdParamsSchema)],
    },
    async (request) => {
      const user = (request as Partial<AuthenticatedRequest>).user;
      const { postId } = request.params as { postId: string };
      return services.post.get(postId, user?.id);
    },
  );

  app.put(
    "/posts/:postId/like",
    { preHandler: [authenticate, validateParams(postIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { postId } = request.params as { postId: string };
      return services.post.setLike(user.id, postId, true);
    },
  );

  app.delete(
    "/posts/:postId/like",
    { preHandler: [authenticate, validateParams(postIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { postId } = request.params as { postId: string };
      return services.post.setLike(user.id, postId, false);
    },
  );

  app.get(
    "/vendors/me/posts",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.post.listOwn(user.id) };
    },
  );

  app.post(
    "/vendors/me/posts",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(createPostBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.post.create(
        user.id,
        request.body as Parameters<typeof services.post.create>[1],
      );
    },
  );

  app.delete(
    "/vendors/me/posts/:postId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(postIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { postId } = request.params as { postId: string };
      return services.post.delete(user.id, postId);
    },
  );

  app.get(
    "/vendors/me/jobs",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.verticals.listVendorJobs(user.id) };
    },
  );

  app.post(
    "/vendors/me/jobs",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(createJobBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.verticals.createJob
      >[1];
      return services.verticals.createJob(user.id, body);
    },
  );

  app.get(
    "/vendors/me/jobs/:jobId/applications",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(jobIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { jobId } = request.params as { jobId: string };
      return {
        data: await services.verticals.listJobApplications(user.id, jobId),
      };
    },
  );

  app.patch(
    "/vendors/me/jobs/:jobId/applications/:applicationId/status",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(jobApplicationIdParamsSchema),
        validateBody(jobApplicationStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { jobId, applicationId } = request.params as {
        jobId: string;
        applicationId: string;
      };
      const body = request.body as {
        status: "VIEWED" | "REJECTED" | "ACCEPTED";
      };
      return services.verticals.updateJobApplicationStatus(
        user.id,
        jobId,
        applicationId,
        body.status,
      );
    },
  );

  app.get(
    "/vendors/me/table-bookings",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return {
        data: await services.verticals.listVendorTableBookings(user.id),
      };
    },
  );

  app.get("/services", async () => {
    const servicesList = await repos.services.listAvailable();
    return {
      data: servicesList.map((service) => ({
        id: service.id,
        vendorId: service.vendorId,
        name: service.name,
        description: service.description,
        priceMinor: Math.round(Number(service.price) * 100),
        durationMinutes: service.durationMinutes,
        imageUrl: service.imageUrl,
      })),
    };
  });

  app.post(
    "/reports",
    { preHandler: [authenticate, validateBody(reportCreateBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.report.createReport
      >[1];
      return services.report.createReport(user.id, body);
    },
  );

  app.post(
    "/me/devices",
    { preHandler: [authenticate, validateBody(deviceRegisterBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        fcmToken: string;
        platform: string;
        appVersion?: string;
      };
      return services.device.registerDevice(user.id, body);
    },
  );

  app.delete(
    "/me/devices",
    { preHandler: [authenticate] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { fcmToken?: string };
      if (!body?.fcmToken) {
        throw badRequest("fcmToken is required");
      }
      return services.device.unregisterDevice(user.id, body.fcmToken);
    },
  );

  app.post(
    "/service-bookings",
    {
      preHandler: [
        authenticate,
        requireCustomer,
        validateBody(serviceBookingCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.verticals.createServiceBooking
      >[1];
      return services.verticals.createServiceBooking(user.id, body);
    },
  );

  app.get(
    "/service-bookings",
    { preHandler: [authenticate, requireCustomer] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return {
        data: await services.verticals.listCustomerServiceBookings(user.id),
      };
    },
  );

  app.patch(
    "/service-bookings/:bookingId/status",
    {
      preHandler: [
        authenticate,
        requireCustomer,
        validateParams(bookingIdParamsSchema),
        validateBody(
          z.object({
            status: z.literal("CANCELLED"),
          }),
        ),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { bookingId } = request.params as { bookingId: string };
      return services.verticals.cancelCustomerServiceBooking(
        user.id,
        bookingId,
      );
    },
  );

  app.get(
    "/vendors/me/service-bookings",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return {
        data: await services.verticals.listVendorServiceBookings(user.id),
      };
    },
  );

  app.patch(
    "/vendors/me/service-bookings/:bookingId/status",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(serviceBookingStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { bookingId } = request.params as { bookingId: string };
      const body = request.body as {
        status: "CONFIRMED" | "SCHEDULED" | "CANCELLED" | "COMPLETED" | "NO_SHOW";
      };
      return services.verticals.updateServiceBookingStatus(
        user.id,
        bookingId,
        body.status,
      );
    },
  );

  app.patch(
    "/vendors/me/table-bookings/:bookingId/status",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(tableBookingStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { bookingId } = request.params as { bookingId: string };
      const body = request.body as {
        status: "CONFIRMED" | "CANCELLED" | "COMPLETED" | "NO_SHOW";
      };
      return services.verticals.updateTableBookingStatus(
        user.id,
        bookingId,
        body.status,
        true,
      );
    },
  );

  app.get("/events", async (request) => {
    const limit = Number((request.query as { limit?: string }).limit ?? 50);
    return { data: await services.verticals.listLocalEvents({ limit }) };
  });

  app.get(
    "/events/:eventId",
    { preHandler: validateParams(eventIdParamsSchema) },
    async (request) => {
      const { eventId } = request.params as { eventId: string };
      return services.verticals.getLocalEvent(eventId);
    },
  );

  app.post(
    "/events/:eventId/tickets",
    {
      preHandler: [
        authenticate,
        validateParams(eventIdParamsSchema),
        validateBody(eventTicketCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { eventId } = request.params as { eventId: string };
      const body = request.body as { quantity?: number };
      return services.eventTickets.purchase(user.id, eventId, body.quantity ?? 1);
    },
  );

  app.get(
    "/master-products",
    { preHandler: [validateQuery(masterProductsListQuerySchema)] },
    async (request) => {
      const query = request.query as {
        categorySlug?: string;
        q?: string;
        kind?: "product" | "dish" | "service";
      };
      return services.masterCatalog.list(query);
    },
  );

  app.get(
    "/master-products/search",
    { preHandler: [validateQuery(masterProductsSearchQuerySchema)] },
    async (request) => {
      const query = request.query as { q?: string; categorySlug?: string };
      const q = String(query.q ?? "").trim();
      if (!q) {
        return { data: [] };
      }
      return {
        data: await services.masterCatalog.search(q, query.categorySlug),
      };
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/connect",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaConnectBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as ReturnType<
        typeof billingBabaConnectBodySchema.parse
      >;
      return services.billingBaba.connect(user.id, body);
    },
  );

  app.get(
    "/vendors/me/integrations/billing-baba",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      return integration.getStatus(vendor.id);
    },
  );

  app.get(
    "/vendors/me/integrations/billing-baba/status",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      return integration.getStatus(vendor.id);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/resync",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaResyncBodySchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      return integration.resyncVendorDisplay(vendor.id);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/link/preview",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaLinkPreviewBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      const { forbidden } = await import("../utils/errors.js");
      if (!vendor.ownerUserId || vendor.ownerUserId !== user.id) {
        throw forbidden("Only the vendor owner can link Billing Baba");
      }
      const body = request.body as z.infer<typeof billingBabaLinkPreviewBodySchema>;
      return integration.linkPreview(
        vendor.id,
        user.id,
        {
          linkChallengeId: body.link_challenge_id,
          challengeCode: body.challenge_code,
        },
        request.ip,
      );
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/link/complete",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaLinkCompleteBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const body = request.body as z.infer<typeof billingBabaLinkCompleteBodySchema>;
      const idempotencyKey =
        (request.headers["idempotency-key"] as string | undefined)?.trim() ||
        body.idempotency_key;
      let linkChallengeId = body.link_challenge_id;
      let challengeCode = body.challenge_code;
      if (body.qr_payload?.trim()) {
        const { parsePairingQr } = await import("../utils/parse-pairing-qr.js");
        const { badRequest } = await import("../utils/errors.js");
        try {
          const parsed = parsePairingQr(body.qr_payload);
          linkChallengeId = parsed.linkChallengeId;
          challengeCode = parsed.challengeCode;
        } catch (error) {
          throw badRequest(
            error instanceof Error ? error.message : "Invalid QR payload",
          );
        }
      }
      if (!linkChallengeId || !challengeCode) {
        const { badRequest } = await import("../utils/errors.js");
        throw badRequest("link_challenge_id and challenge_code are required");
      }
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Billing Baba integration is not configured",
          503,
          "BB_NOT_CONFIGURED",
          false,
        );
      }
      if (!vendor.ownerUserId || vendor.ownerUserId !== user.id) {
        const { forbidden } = await import("../utils/errors.js");
        throw forbidden("Only the vendor owner can complete Billing Baba linking");
      }
      return integration.linkComplete({
        vendorId: vendor.id,
        userId: user.id,
        linkChallengeId,
        challengeCode,
        idempotencyKey,
      });
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/disconnect",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaDisconnectBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      if (!vendor.ownerUserId || vendor.ownerUserId !== user.id) {
        const { forbidden } = await import("../utils/errors.js");
        throw forbidden("Only the vendor owner can disconnect Billing Baba");
      }
      return integration.disconnect(vendor.id, user.id);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/reconnect",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaReconnectBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const body = request.body as z.infer<typeof billingBabaReconnectBodySchema>;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      if (!vendor.ownerUserId || vendor.ownerUserId !== user.id) {
        const { forbidden } = await import("../utils/errors.js");
        throw forbidden("Only the vendor owner can reconnect Billing Baba");
      }
      return integration.reconnect(vendor.id, user.id, body.idempotency_key);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/credentials/rotate",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaCredentialsRotateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const body = request.body as z.infer<
        typeof billingBabaCredentialsRotateBodySchema
      >;
      if (!app.config.billingBabaVendorRotateEnabled) {
        const { IntegrationErrors } = await import(
          "../integrations/integration-app-error.js"
        );
        throw IntegrationErrors.vendorRotateDisabled();
      }
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      if (!vendor.ownerUserId || vendor.ownerUserId !== user.id) {
        const { forbidden } = await import("../utils/errors.js");
        throw forbidden("Only the vendor owner can rotate Billing Baba credentials");
      }
      return integration.rotateCredentials(
        vendor.id,
        user.id,
        body.idempotency_key,
      );
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/partner/ping",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(billingBabaPartnerPingBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const integration = services.billingBabaIntegration;
      if (!integration) {
        const { integrationError } = await import("../utils/errors.js");
        throw integrationError(
          "Integration is not configured",
          503,
          "INTEGRATION_NOT_CONFIGURED",
          false,
        );
      }
      if (!vendor.ownerUserId || vendor.ownerUserId !== user.id) {
        const { forbidden } = await import("../utils/errors.js");
        throw forbidden("Only the vendor owner can test the Billing Baba connection");
      }
      return integration.pingBillingBabaPeer(vendor.id, app.config);
    },
  );

  app.get(
    "/vendors/me/integrations/billing-baba/reconciliation",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.integrationReconcile.getReconciliationStatus(user.id);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/reconciliation/run",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(catalogReconcileRunBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.integrationReconcile.triggerCatalogReconcile(user.id);
    },
  );

  app.get(
    "/vendors/me/integrations/billing-baba/catalog/import-candidates",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateQuery(catalogImportCandidatesQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as z.infer<
        typeof catalogImportCandidatesQuerySchema
      >;
      return services.integrationReconcile.listCatalogImportCandidates(user.id, {
        cursor: query.cursor,
        limit: query.limit,
      });
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/catalog/import",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(catalogImportBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as z.infer<typeof catalogImportBodySchema>;
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.integrationReconcile.importCatalogProducts(
        user.id,
        body,
        idempotencyKey,
      );
    },
  );

  app.get(
    "/vendors/me/integrations/billing-baba/entity-mappings",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateQuery(entityMappingsListQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as z.infer<typeof entityMappingsListQuerySchema>;
      return services.integrationReconcile.listEntityMappings(user.id, {
        entityType: query.entity_type,
        mappingStatus: query.mapping_status,
        cursor: query.cursor,
        limit: query.limit,
      });
    },
  );

  app.patch(
    "/vendors/me/integrations/billing-baba/settings",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(pricingSettingsPatchSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as z.infer<typeof pricingSettingsPatchSchema>;
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.integrationPricing.patchSettings(user.id, body, idempotencyKey);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/pricing/reconcile",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(priceReconcileBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as z.infer<typeof priceReconcileBodySchema>;
      return services.integrationPricing.triggerPriceReconcile(user.id, body);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/reservations",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(reservationCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as z.infer<typeof reservationCreateBodySchema>;
      return services.integrationAvailability.createReservation(user.id, body);
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/reservations/:reservationId/release",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(z.object({ reservationId: z.string().uuid() })),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const params = request.params as { reservationId: string };
      return services.integrationAvailability.releaseReservation(
        user.id,
        params.reservationId,
      );
    },
  );

  app.post(
    "/vendors/me/integrations/billing-baba/reservations/:reservationId/consume",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(z.object({ reservationId: z.string().uuid() })),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const params = request.params as { reservationId: string };
      return services.integrationAvailability.consumeReservation(
        user.id,
        params.reservationId,
      );
    },
  );

  app.get(
    "/vendors/me/orders/:orderId/billing-baba",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(z.object({ orderId: z.string().uuid() })),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const params = request.params as { orderId: string };
      return services.integrationOrderBridge.getOrderBillingBabaRef(
        user.id,
        params.orderId,
      );
    },
  );

  app.patch(
    "/vendors/me/integrations/billing-baba/entity-mappings/:entityMappingId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(entityMappingIdParamsSchema),
        validateBody(entityMappingPatchBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const params = request.params as z.infer<typeof entityMappingIdParamsSchema>;
      const body = request.body as z.infer<typeof entityMappingPatchBodySchema>;
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.integrationReconcile.patchEntityMapping(
        user.id,
        params.entityMappingId,
        body,
        idempotencyKey,
      );
    },
  );

  app.post(
    "/vendors/me/products/bulk-availability",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(bulkAvailabilityBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        catalogSectionId?: string;
        categoryId?: string;
        isAvailable: boolean;
      };
      return services.vendorCatalog.bulkUpdateAvailability(user.id, body);
    },
  );

  app.get(
    "/ads/wallet",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.ads.getAdWallet(user.id);
    },
  );

  app.get(
    "/ads/wallet/transactions",
    {
      preHandler: [authenticate, requireVendor, validateQuery(paginationQuerySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as { limit?: number };
      return services.ads.listAdWalletTransactions(user.id, query.limit);
    },
  );

  app.post(
    "/ads/wallet/top-ups",
    { preHandler: [authenticate, requireVendor, validateBody(walletTopUpBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { amountMinor: number };
      return services.ads.createAdWalletTopUp(user.id, body.amountMinor);
    },
  );

  app.post(
    "/ads/wallet/top-ups/verify",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(walletTopUpVerifyBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        razorpayOrderId: string;
        razorpayPaymentId: string;
        razorpaySignature: string;
      };
      return services.ads.verifyAdWalletTopUp(user.id, body);
    },
  );

  app.post(
    "/ads/campaigns",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(adCampaignCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.ads.createCampaign
      >[1];
      return services.ads.createCampaign(user.id, body);
    },
  );

  app.get(
    "/ads/campaigns",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateQuery(paginationQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as { limit?: number; cursor?: string };
      return services.ads.listCampaigns(user.id, query.limit, query.cursor);
    },
  );

  app.get(
    "/ads/campaigns/:id",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(adCampaignIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      return services.ads.getCampaign(user.id, id);
    },
  );

  app.patch(
    "/ads/campaigns/:id",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(adCampaignIdParamsSchema),
        validateBody(adCampaignUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      const body = request.body as Parameters<
        typeof services.ads.updateCampaign
      >[2];
      return services.ads.updateCampaign(user.id, id, body);
    },
  );

  app.post(
    "/ads/campaigns/:id/pause",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(adCampaignIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      return services.ads.pauseCampaign(user.id, id);
    },
  );

  app.post(
    "/ads/campaigns/:id/resume",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(adCampaignIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      return services.ads.resumeCampaign(user.id, id);
    },
  );

  app.get(
    "/ads/campaigns/:id/analytics",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(adCampaignIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      return services.ads.getCampaignAnalytics(user.id, id);
    },
  );

  app.get("/home-banners", async () =>
    services.admin.listHomeBanners({ activeOnly: true }),
  );

  app.get(
    "/ads/placements/home",
    {
      preHandler: [optionalAuthenticate, validateQuery(adPlacementQuerySchema)],
    },
    async (request) => {
      const query = request.query as {
        lat?: number;
        lng?: number;
        categoryId?: string;
        limit?: number;
      };
      return services.ads.getHomePlacements(query);
    },
  );

  app.get(
    "/ads/placements/search",
    {
      preHandler: [optionalAuthenticate, validateQuery(adPlacementQuerySchema)],
    },
    async (request) => {
      const query = request.query as {
        lat?: number;
        lng?: number;
        query?: string;
        categoryId?: string;
        limit?: number;
      };
      return services.ads.getSearchPlacements(query);
    },
  );

  app.get(
    "/ads/placements/category",
    {
      preHandler: [optionalAuthenticate, validateQuery(adPlacementQuerySchema)],
    },
    async (request) => {
      const query = request.query as {
        lat?: number;
        lng?: number;
        categoryId?: string;
        category?: string;
        limit?: number;
      };
      return services.ads.getCategoryPlacements(query);
    },
  );

  app.get(
    "/ads/placements/jobs",
    {
      preHandler: [optionalAuthenticate, validateQuery(adPlacementQuerySchema)],
    },
    async (request) => {
      const query = request.query as {
        lat?: number;
        lng?: number;
        limit?: number;
      };
      return services.ads.getJobPlacements(query);
    },
  );

  app.post(
    "/ads/:id/impression",
    {
      preHandler: [
        optionalAuthenticate,
        validateParams(adIdParamsSchema),
        validateQuery(adTrackingQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      const query = request.query as {
        placement?: "home" | "search" | "category" | "jobs";
        categoryId?: string;
        lat?: number;
        lng?: number;
        query?: string;
      };
      return services.ads.recordImpression(id, user?.id, query);
    },
  );

  app.post(
    "/ads/:id/click",
    {
      preHandler: [
        optionalAuthenticate,
        validateParams(adIdParamsSchema),
        validateQuery(adTrackingQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { id } = request.params as { id: string };
      const query = request.query as {
        placement?: "home" | "search" | "category" | "jobs";
        categoryId?: string;
        lat?: number;
        lng?: number;
        query?: string;
      };
      return services.ads.recordClick(id, user?.id, query);
    },
  );

  app.post(
    "/visual-search/identify",
    { preHandler: [authenticate, validateBody(visualSearchBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        imageAssetId: string;
        lat: number;
        lng: number;
        radiusMeters: number;
      };
      return services.visualSearch.identify(user.id, body);
    },
  );

  app.post(
    "/vendors/me/media/enhance",
    {
      preHandler: [authenticate, validateBody(imageEnhanceBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        assetId: string;
        kind?: "product" | "dish" | "service";
      };
      return services.media.enhanceImage(user.id, body.assetId, body.kind);
    },
  );

  app.get(
    "/delivery/me",
    { preHandler: [authenticate, requireDeliveryPartner] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.delivery.getMe(user.id);
    },
  );

  app.patch(
    "/delivery/me",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateBody(deliveryProfileBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { name?: string; vehicleType?: string };
      return services.delivery.updateProfile(user.id, body);
    },
  );

  app.patch(
    "/delivery/me/status",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateBody(deliveryAvailabilityBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { availabilityStatus: "ONLINE" | "OFFLINE" };
      return services.delivery.setAvailability(user.id, body.availabilityStatus);
    },
  );

  app.get(
    "/delivery/me/assignments",
    { preHandler: [authenticate, requireDeliveryPartner] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.delivery.listAssignments(user.id);
    },
  );

  app.get(
    "/delivery/me/assignments/:deliveryId",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      return services.delivery.getAssignment(user.id, deliveryId);
    },
  );

  app.post(
    "/delivery/me/assignments/:deliveryId/accept",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      return services.delivery.acceptAssignment(user.id, deliveryId);
    },
  );

  app.post(
    "/delivery/me/assignments/:deliveryId/reject",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
        validateBody(deliveryRejectBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      const body = request.body as { reason?: string };
      return services.delivery.rejectAssignment(user.id, deliveryId, body.reason);
    },
  );

  app.post(
    "/delivery/me/assignments/:deliveryId/pickup",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      return services.delivery.markPickedUp(user.id, deliveryId);
    },
  );

  app.post(
    "/delivery/me/assignments/:deliveryId/out-for-delivery",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      return services.delivery.markOutForDelivery(user.id, deliveryId);
    },
  );

  app.post(
    "/delivery/me/assignments/:deliveryId/deliver",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      return services.delivery.markDelivered(user.id, deliveryId);
    },
  );

  app.post(
    "/delivery/me/assignments/:deliveryId/fail",
    {
      preHandler: [
        authenticate,
        requireDeliveryPartner,
        validateParams(deliveryIdParamsSchema),
        validateBody(deliveryFailBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { deliveryId } = request.params as { deliveryId: string };
      const body = request.body as { reason?: string };
      return services.delivery.markFailed(user.id, deliveryId, body.reason);
    },
  );

  if (app.config.apiEnv !== "production") {
    app.post("/dev/relocate-vendors", async (request) => {
      const secret = request.headers["x-dev-relocate-secret"];
      if (
        !verifyDevRelocateSecret(
          typeof secret === "string" ? secret : undefined,
          app.config.devRelocateSecret,
        )
      ) {
        throw badRequest("Invalid dev relocate secret");
      }

      const body = request.body as { lat?: number; lng?: number };
      const lat = Number(body.lat);
      const lng = Number(body.lng);
      if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
        throw badRequest("lat and lng are required");
      }

      const { vendorsUpdated, jobsUpdated } = await relocateSeedData(
        app.db!,
        lat,
        lng,
      );
      return {
        success: true,
        updated: vendorsUpdated,
        vendorsUpdated,
        jobsUpdated,
        lat,
        lng,
      };
    });
  }
}
