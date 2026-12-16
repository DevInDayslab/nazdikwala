import type { FastifyInstance, FastifyReply, FastifyRequest } from "fastify";
import { timingSafeEqual } from "node:crypto";

import { authenticate } from "../middleware/authenticate.js";
import { requireRoles } from "../middleware/authorize.js";
import {
  validateBody,
  validateParams,
  validateQuery,
} from "../middleware/validate.js";
import { createPartnerHmacPreHandler } from "../middleware/partner-hmac.js";
import {
  bbOrderWebhookSchema,
  syncEventEnvelopeSchema,
} from "../validators/integration-sync.js";
import { badRequest } from "../utils/errors.js";
import {
  adminAdCampaignsQuerySchema,
  adminAdCampaignReviewBodySchema,
  adminBroadcastBodySchema,
  adminCouponStatusBodySchema,
  adminCouponsQuerySchema,
  adminDeliveryPartnersQuerySchema,
  adminDeliveryVerificationBodySchema,
  adminDisputeResolveBodySchema,
  adminMasterProductsQuerySchema,
  adminMasterProductRequestsQuerySchema,
  adminMasterProductRequestReviewBodySchema,
  adminMasterProductBodySchema,
  adminMasterProductPatchBodySchema,
  masterProductIdParamsSchema,
  adminCategoryBodySchema,
  adminHomeBannerBodySchema,
  adminHomeBannerPatchBodySchema,
  homeBannerIdParamsSchema,
  adminCategoryPatchBodySchema,
  categoryIdParamsSchema,
  adminCustomListingsQuerySchema,
  adminCustomListingReviewBodySchema,
  customListingIdParamsSchema,
  masterProductRequestIdParamsSchema,
  adminOrdersQuerySchema,
  adminPaginationQuerySchema,
  adminPasswordLoginBodySchema,
  adminPaymentsQuerySchema,
  adminPlatformCouponBodySchema,
  adminUserStatusBodySchema,
  adminUsersQuerySchema,
  adminVendorVerificationBodySchema,
  adminVendorsQuerySchema,
  vendorStatusBodySchema,
  adCampaignIdParamsSchema,
  authLoginBodySchema,
  couponIdParamsSchema,
  deliveryPartnerIdParamsSchema,
  orderIdParamsSchema,
  reportIdParamsSchema,
  reportResolveBodySchema,
  storyIdParamsSchema,
  userIdParamsSchema,
  vendorIdParamsSchema,
} from "../validators/index.js";

const adminAuth = [authenticate, requireRoles("ADMIN")];

export async function registerAdminRoutes(app: FastifyInstance) {
  const services = app.services!;

  app.post(
    "/admin/auth/login",
    { preHandler: validateBody(adminPasswordLoginBodySchema) },
    async (request) => {
      const body = request.body as { identifier: string; password: string };
      return services.admin.loginWithPassword(body.identifier, body.password);
    },
  );

  app.post(
    "/admin/auth/login/phone",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.admin.loginWithMsg91(body.access_token);
    },
  );

  app.get(
    "/admin/dashboard",
    { preHandler: adminAuth },
    async () => services.admin.getDashboard(),
  );

  app.get(
    "/admin/analytics",
    { preHandler: adminAuth },
    async () => services.admin.getAnalytics(),
  );

  app.get(
    "/admin/users",
    { preHandler: [...adminAuth, validateQuery(adminUsersQuerySchema)] },
    async (request) => {
      const query = request.query as {
        search?: string;
        role?: "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER";
        isActive?: boolean;
        limit?: number;
        offset?: number;
      };
      return services.admin.listUsers(query);
    },
  );

  app.get(
    "/admin/users/:userId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(userIdParamsSchema),
      ],
    },
    async (request) => {
      const { userId } = request.params as { userId: string };
      return services.admin.getUser(userId);
    },
  );

  app.patch(
    "/admin/users/:userId/status",
    {
      preHandler: [
        ...adminAuth,
        validateParams(userIdParamsSchema),
        validateBody(adminUserStatusBodySchema),
      ],
    },
    async (request) => {
      const { userId } = request.params as { userId: string };
      const body = request.body as { isActive: boolean };
      return services.admin.updateUserStatus(userId, body.isActive);
    },
  );

  app.get(
    "/admin/vendors",
    { preHandler: [...adminAuth, validateQuery(adminVendorsQuerySchema)] },
    async (request) => {
      const query = request.query as {
        search?: string;
        verificationStatus?: "PENDING" | "VERIFIED" | "REJECTED" | "SUSPENDED";
        operationalStatus?: "OPEN" | "CLOSED" | "BUSY";
        limit?: number;
        offset?: number;
      };
      return services.admin.listVendors(query);
    },
  );

  app.get(
    "/admin/vendors/pending",
    { preHandler: adminAuth },
    async () => ({ data: await services.admin.listPendingVendors() }),
  );

  app.get(
    "/admin/vendors/:vendorId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(vendorIdParamsSchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      return services.admin.getVendor(vendorId);
    },
  );

  app.get(
    "/admin/vendors/:vendorId/products",
    {
      preHandler: [
        ...adminAuth,
        validateParams(vendorIdParamsSchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      return services.admin.getVendorProducts(vendorId);
    },
  );

  app.get(
    "/admin/vendors/:vendorId/orders",
    {
      preHandler: [
        ...adminAuth,
        validateParams(vendorIdParamsSchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const limit = Number((request.query as { limit?: string }).limit) || 25;
      return services.admin.getVendorOrders(vendorId, limit);
    },
  );

  app.post(
    "/admin/vendors/:vendorId/verification",
    {
      preHandler: [
        ...adminAuth,
        validateParams(vendorIdParamsSchema),
        validateBody(adminVendorVerificationBodySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const body = request.body as {
        status: "VERIFIED" | "REJECTED" | "SUSPENDED";
        notes?: string;
      };
      return services.admin.updateVendorVerification(
        vendorId,
        body.status,
        body.notes,
      );
    },
  );

  app.patch(
    "/admin/vendors/:vendorId/status",
    {
      preHandler: [
        ...adminAuth,
        validateParams(vendorIdParamsSchema),
        validateBody(vendorStatusBodySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const body = request.body as {
        operationalStatus: "OPEN" | "CLOSED" | "BUSY";
      };
      return services.admin.updateVendorOperationalStatus(
        vendorId,
        body.operationalStatus,
      );
    },
  );

  app.get(
    "/admin/orders",
    { preHandler: [...adminAuth, validateQuery(adminOrdersQuerySchema)] },
    async (request) => {
      const query = request.query as Record<string, string | number | undefined>;
      return services.admin.listOrders({
        search: query.search as string | undefined,
        orderStatus: query.orderStatus as string | undefined,
        paymentStatus: query.paymentStatus as string | undefined,
        paymentMode: query.paymentMode as string | undefined,
        vendorId: query.vendorId as string | undefined,
        userId: query.userId as string | undefined,
        limit: query.limit as number | undefined,
        offset: query.offset as number | undefined,
      });
    },
  );

  app.get(
    "/admin/orders/:orderId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(orderIdParamsSchema),
      ],
    },
    async (request) => {
      const { orderId } = request.params as { orderId: string };
      return services.admin.getOrder(orderId);
    },
  );

  app.post(
    "/admin/orders/:orderId/refunds",
    {
      preHandler: [
        ...adminAuth,
        validateParams(orderIdParamsSchema),
      ],
    },
    async (request) => {
      const { orderId } = request.params as { orderId: string };
      const body = (request.body ?? {}) as { reason?: string };
      const refund = await services.order.refundCapturedOrder(orderId, body.reason);
      if (!refund) {
        return { success: false, message: "Order is not in a refundable state" };
      }
      return { success: true, refund };
    },
  );

  app.get(
    "/admin/orders/disputed",
    { preHandler: adminAuth },
    async () => ({ data: await services.admin.listDisputedOrders() }),
  );

  app.post(
    "/admin/orders/:orderId/dispute/resolve",
    {
      preHandler: [
        ...adminAuth,
        validateParams(orderIdParamsSchema),
        validateBody(adminDisputeResolveBodySchema),
      ],
    },
    async (request) => {
      const { orderId } = request.params as { orderId: string };
      const body = request.body as {
        resolution: "confirm_payment" | "cancel_order";
        notes?: string;
      };
      return services.admin.resolveDisputedOrder(
        orderId,
        body.resolution,
        body.notes,
      );
    },
  );

  app.get(
    "/admin/payments",
    { preHandler: [...adminAuth, validateQuery(adminPaymentsQuerySchema)] },
    async (request) => {
      const query = request.query as {
        status?: string;
        paymentMode?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listPayments(query);
    },
  );

  app.get(
    "/admin/settlements",
    { preHandler: adminAuth },
    async (request) => {
      const query = request.query as {
        vendorId?: string;
        status?: string;
        limit?: string;
      };
      const rows = await services.payment.listSettlements({
        beneficiaryId: query.vendorId,
        status: query.status,
        limit: query.limit ? parseInt(query.limit, 10) : undefined,
      });
      return { data: rows, total: rows.length };
    },
  );

  app.post(
    "/admin/settlements/run",
    { preHandler: adminAuth },
    async () => {
      const results = await services.payment.runVendorSettlements();
      return { settled: results.length, settlements: results };
    },
  );

  app.get(
    "/admin/refunds",
    { preHandler: [...adminAuth, validateQuery(adminPaginationQuerySchema)] },
    async (request) => {
      const query = request.query as { limit?: number; offset?: number };
      return services.admin.listRefunds(query);
    },
  );

  app.get(
    "/admin/delivery-partners",
    {
      preHandler: [
        ...adminAuth,
        validateQuery(adminDeliveryPartnersQuerySchema),
      ],
    },
    async (request) => {
      const query = request.query as {
        verificationStatus?: string;
        availabilityStatus?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listDeliveryPartners(query);
    },
  );

  app.get(
    "/admin/delivery-partners/:partnerId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(deliveryPartnerIdParamsSchema),
      ],
    },
    async (request) => {
      const { partnerId } = request.params as { partnerId: string };
      return services.admin.getDeliveryPartner(partnerId);
    },
  );

  app.post(
    "/admin/delivery-partners/:partnerId/verification",
    {
      preHandler: [
        ...adminAuth,
        validateParams(deliveryPartnerIdParamsSchema),
        validateBody(adminDeliveryVerificationBodySchema),
      ],
    },
    async (request) => {
      const { partnerId } = request.params as { partnerId: string };
      const body = request.body as {
        verificationStatus: "VERIFIED" | "REJECTED" | "SUSPENDED";
      };
      return services.admin.updateDeliveryPartnerVerification(
        partnerId,
        body.verificationStatus,
      );
    },
  );

  app.get(
    "/admin/ad-campaigns",
    { preHandler: [...adminAuth, validateQuery(adminAdCampaignsQuerySchema)] },
    async (request) => {
      const query = request.query as {
        status?: string;
        vendorId?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listAdCampaigns(query);
    },
  );

  app.get(
    "/admin/ad-campaigns/:id",
    {
      preHandler: [
        ...adminAuth,
        validateParams(adCampaignIdParamsSchema),
      ],
    },
    async (request) => {
      const { id } = request.params as { id: string };
      return services.admin.getAdCampaign(id);
    },
  );

  app.post(
    "/admin/ad-campaigns/:id/review",
    {
      preHandler: [
        ...adminAuth,
        validateParams(adCampaignIdParamsSchema),
        validateBody(adminAdCampaignReviewBodySchema),
      ],
    },
    async (request) => {
      const { id } = request.params as { id: string };
      const body = request.body as {
        action: "APPROVE" | "REJECT";
        reason?: string;
      };
      return services.admin.reviewAdCampaign(id, body.action, body.reason);
    },
  );

  app.get(
    "/admin/coupons",
    { preHandler: [...adminAuth, validateQuery(adminCouponsQuerySchema)] },
    async (request) => {
      const query = request.query as {
        fundingSource?: string;
        isActive?: boolean;
        vendorId?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listCoupons(query);
    },
  );

  app.post(
    "/admin/coupons",
    {
      preHandler: [
        ...adminAuth,
        validateBody(adminPlatformCouponBodySchema),
      ],
    },
    async (request) => {
      const body = request.body as {
        code: string;
        discountType: "PERCENTAGE" | "FIXED_AMOUNT" | "FREE_DELIVERY";
        discountValue: string;
        maximumDiscount?: string;
        minimumOrderValue?: string;
        usageLimit?: number;
        perUserLimit?: number;
        startsAt?: string;
        expiresAt?: string;
        label?: string;
      };
      return services.admin.createPlatformCoupon(body);
    },
  );

  app.patch(
    "/admin/coupons/:couponId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(couponIdParamsSchema),
        validateBody(adminCouponStatusBodySchema),
      ],
    },
    async (request) => {
      const { couponId } = request.params as { couponId: string };
      const body = request.body as { isActive: boolean };
      return services.admin.updateCouponStatus(couponId, body.isActive);
    },
  );

  app.get(
    "/admin/categories",
    { preHandler: adminAuth },
    async () => services.admin.listCategories(),
  );

  app.post(
    "/admin/categories",
    {
      preHandler: [...adminAuth, validateBody(adminCategoryBodySchema)],
    },
    async (request) => {
      const body = request.body as {
        name: string;
        vendorKind?: "SHOP" | "SERVICE_PROVIDER";
        slug?: string;
        icon?: string;
        imageUrl?: string;
      };
      return services.admin.createCategory(body);
    },
  );

  app.patch(
    "/admin/categories/:categoryId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(categoryIdParamsSchema),
        validateBody(adminCategoryPatchBodySchema),
      ],
    },
    async (request) => {
      const { categoryId } = request.params as { categoryId: string };
      const body = request.body as {
        name?: string;
        vendorKind?: "SHOP" | "SERVICE_PROVIDER";
        icon?: string | null;
        imageUrl?: string | null;
        isActive?: boolean;
      };
      return services.admin.updateCategory(categoryId, body);
    },
  );

  app.delete(
    "/admin/categories/:categoryId",
    {
      preHandler: [...adminAuth, validateParams(categoryIdParamsSchema)],
    },
    async (request) => {
      const { categoryId } = request.params as { categoryId: string };
      return services.admin.deleteCategory(categoryId);
    },
  );

  app.get(
    "/admin/home-banners",
    { preHandler: adminAuth },
    async () => services.admin.listHomeBanners(),
  );

  app.post(
    "/admin/home-banners",
    { preHandler: [...adminAuth, validateBody(adminHomeBannerBodySchema)] },
    async (request) =>
      services.admin.createHomeBanner(
        request.body as Parameters<typeof services.admin.createHomeBanner>[0],
      ),
  );

  app.patch(
    "/admin/home-banners/:bannerId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(homeBannerIdParamsSchema),
        validateBody(adminHomeBannerPatchBodySchema),
      ],
    },
    async (request) => {
      const { bannerId } = request.params as { bannerId: string };
      return services.admin.updateHomeBanner(
        bannerId,
        request.body as Parameters<typeof services.admin.updateHomeBanner>[1],
      );
    },
  );

  app.delete(
    "/admin/home-banners/:bannerId",
    { preHandler: [...adminAuth, validateParams(homeBannerIdParamsSchema)] },
    async (request) => {
      const { bannerId } = request.params as { bannerId: string };
      return services.admin.deleteHomeBanner(bannerId);
    },
  );

  app.get(
    "/admin/master-products",
    {
      preHandler: [
        ...adminAuth,
        validateQuery(adminMasterProductsQuerySchema),
      ],
    },
    async (request) => {
      const query = request.query as {
        search?: string;
        categorySlug?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listMasterProducts(query);
    },
  );

  app.post(
    "/admin/master-products",
    {
      preHandler: [...adminAuth, validateBody(adminMasterProductBodySchema)],
    },
    async (request) => {
      const body = request.body as {
        name: string;
        categorySlug: string;
        brand?: string | null;
        section?: string | null;
        kind?: "product" | "dish" | "service";
        suggestedMrpMinor?: number | null;
        quantityLabel?: string | null;
        isVeg?: boolean | null;
        description?: string | null;
        imageUrl?: string | null;
        isActive?: boolean;
      };
      return services.admin.createMasterProduct(body);
    },
  );

  app.patch(
    "/admin/master-products/:productId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(masterProductIdParamsSchema),
        validateBody(adminMasterProductPatchBodySchema),
      ],
    },
    async (request) => {
      const { productId } = request.params as { productId: string };
      const body = request.body as {
        name?: string;
        categorySlug?: string;
        brand?: string | null;
        section?: string | null;
        kind?: "product" | "dish" | "service";
        suggestedMrpMinor?: number | null;
        quantityLabel?: string | null;
        isVeg?: boolean | null;
        description?: string | null;
        imageUrl?: string | null;
        isActive?: boolean;
      };
      return services.admin.updateMasterProduct(productId, body);
    },
  );

  app.delete(
    "/admin/master-products/:productId",
    {
      preHandler: [...adminAuth, validateParams(masterProductIdParamsSchema)],
    },
    async (request) => {
      const { productId } = request.params as { productId: string };
      return services.admin.deleteMasterProduct(productId);
    },
  );

  app.get(
    "/admin/master-product-requests",
    {
      preHandler: [
        ...adminAuth,
        validateQuery(adminMasterProductRequestsQuerySchema),
      ],
    },
    async (request) => {
      const query = request.query as {
        status?: "PENDING" | "APPROVED" | "REJECTED";
        limit?: number;
        offset?: number;
      };
      return services.admin.listMasterProductRequests(query);
    },
  );

  app.post(
    "/admin/master-product-requests/:requestId/review",
    {
      preHandler: [
        ...adminAuth,
        validateParams(masterProductRequestIdParamsSchema),
        validateBody(adminMasterProductRequestReviewBodySchema),
      ],
    },
    async (request) => {
      const { requestId } = request.params as { requestId: string };
      const body = request.body as {
        status: "APPROVED" | "REJECTED";
        adminNotes?: string;
      };
      return services.admin.reviewMasterProductRequest(
        requestId,
        body.status,
        body.adminNotes,
      );
    },
  );

  app.get(
    "/admin/custom-listings",
    {
      preHandler: [
        ...adminAuth,
        validateQuery(adminCustomListingsQuerySchema),
      ],
    },
    async (request) => {
      const query = request.query as {
        kind: "product" | "service";
        limit?: number;
        offset?: number;
      };
      return services.admin.listCustomListings(query);
    },
  );

  app.post(
    "/admin/custom-listings/:listingId/review",
    {
      preHandler: [
        ...adminAuth,
        validateParams(customListingIdParamsSchema),
        validateBody(adminCustomListingReviewBodySchema),
      ],
    },
    async (request) => {
      const { listingId } = request.params as { listingId: string };
      const body = request.body as {
        action: "clear" | "add_to_master";
        kind: "product" | "service";
      };
      return services.admin.reviewCustomListing(
        listingId,
        body.kind,
        body.action,
      );
    },
  );

  app.get(
    "/admin/jobs",
    { preHandler: [...adminAuth, validateQuery(adminPaginationQuerySchema)] },
    async (request) => {
      const query = request.query as {
        status?: string;
        vendorId?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listJobs(query);
    },
  );

  app.get(
    "/admin/services",
    { preHandler: [...adminAuth, validateQuery(adminPaginationQuerySchema)] },
    async (request) => {
      const query = request.query as {
        vendorId?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listServices(query);
    },
  );

  app.get(
    "/admin/table-bookings",
    { preHandler: [...adminAuth, validateQuery(adminPaginationQuerySchema)] },
    async (request) => {
      const query = request.query as {
        status?: string;
        vendorId?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listTableBookings(query);
    },
  );

  app.get(
    "/admin/events",
    { preHandler: [...adminAuth, validateQuery(adminPaginationQuerySchema)] },
    async (request) => {
      const query = request.query as {
        status?: string;
        limit?: number;
        offset?: number;
      };
      return services.admin.listEvents(query);
    },
  );

  app.get(
    "/admin/notifications",
    { preHandler: adminAuth },
    async (request) => {
      const limit = Number((request.query as { limit?: string }).limit) || 50;
      return services.admin.listNotifications(limit);
    },
  );

  app.post(
    "/admin/notifications/broadcast",
    {
      preHandler: [
        ...adminAuth,
        validateBody(adminBroadcastBodySchema),
      ],
    },
    async (request) => {
      const body = request.body as {
        type?: "SYSTEM" | "PROMOTION";
        userId?: string;
        role?: "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER";
        title: string;
        body: string;
      };
      return services.admin.broadcastNotification(body);
    },
  );

  app.get(
    "/admin/reports",
    { preHandler: adminAuth },
    async (request) => {
      const status = (request.query as { status?: string }).status as
        | "PENDING"
        | "REVIEWING"
        | "RESOLVED"
        | "DISMISSED"
        | undefined;
      return { data: await services.admin.listReports(status) };
    },
  );

  app.post(
    "/admin/reports/:reportId/resolve",
    {
      preHandler: [
        ...adminAuth,
        validateParams(reportIdParamsSchema),
        validateBody(reportResolveBodySchema),
      ],
    },
    async (request) => {
      const { reportId } = request.params as { reportId: string };
      const body = request.body as {
        status: "REVIEWING" | "RESOLVED" | "DISMISSED";
        adminNotes?: string;
      };
      return services.admin.resolveReport(
        reportId,
        body.status,
        body.adminNotes,
      );
    },
  );

  app.delete(
    "/admin/stories/:storyId",
    { preHandler: [...adminAuth, validateParams(storyIdParamsSchema)] },
    async (request) => {
      const { storyId } = request.params as { storyId: string };
      return services.admin.removeStory(storyId);
    },
  );

  app.get("/admin/listings/under-review", { preHandler: adminAuth }, async () => ({
    data: await services.listing.listUnderReview(),
  }));

  app.post("/admin/listings/:listingId/moderate", { preHandler: adminAuth }, async (request) => {
    const { listingId } = request.params as { listingId: string };
    const { action } = request.body as { action?: string };
    if (action !== "approve" && action !== "remove") {
      throw badRequest("action must be approve or remove");
    }
    return services.listing.moderate(listingId, action);
  });

  app.get(
    "/admin/settings",
    { preHandler: adminAuth },
    async () => services.admin.getSettings(),
  );
}

export async function registerWebhookRoutes(app: FastifyInstance) {
  const services = app.services!;

  app.get("/webhooks/whatsapp", async (request) => {
    const query = request.query as Record<string, string>;
    const mode = query["hub.mode"];
    const token = query["hub.verify_token"];
    const challenge = query["hub.challenge"];
    const verifyToken = process.env.WHATSAPP_WEBHOOK_VERIFY_TOKEN ?? "";

    if (mode === "subscribe" && token === verifyToken) {
      return challenge;
    }
    throw badRequest("Webhook verification failed");
  });

  app.post("/webhooks/whatsapp", async (request, reply) => {
    const rawBody = request.rawBody ?? "";
    const signature = request.headers["x-hub-signature-256"] as
      | string
      | undefined;
    if (!services.whatsapp.verifyWebhookSignature(rawBody, signature)) {
      return reply.status(401).send({ error: "Invalid signature" });
    }

    const payload = request.body as Record<string, unknown>;
    const replyData = services.whatsapp.parseInteractiveReply(payload);
    if (!replyData) {
      return { received: true };
    }

    const existing = await app.repos!.whatsappEvent.findByExternalId(
      replyData.externalId,
    );
    if (existing) {
      return { received: true, duplicate: true };
    }

    await app.repos!.whatsappEvent.create({
      externalId: replyData.externalId,
      eventType: `interactive_${replyData.action}`,
      orderId: replyData.orderId,
      payload: replyData.raw,
    });

    const order = await app.repos!.order.findById(replyData.orderId);
    if (!order) {
      return { received: true, ignored: true };
    }

    if (replyData.action === "accept") {
      await services.order.acceptOrder(order.vendorId, order.id);
    } else {
      await services.order.rejectOrder(
        order.vendorId,
        order.id,
        "Rejected via WhatsApp",
      );
    }

    return { received: true, processed: true };
  });

  app.post("/webhooks/razorpay", async (request, reply) => {
    const signature = request.headers["x-razorpay-signature"] as
      | string
      | undefined;
    const rawBody = request.rawBody;
    if (signature && rawBody == null) {
      return reply.status(400).send({ error: "Webhook processing failed" });
    }

    try {
      const result = await services.payment.processRazorpayWebhook(
        rawBody ?? "",
        signature,
      );
      return result;
    } catch (error) {
      request.log.error({ err: error }, "razorpay webhook failed");
      return reply.status(400).send({ error: "Webhook processing failed" });
    }
  });

  // App Store Server Notifications V2. The payload is only a hint: the service
  // re-reads the transaction from Apple before changing anything.
  app.post("/webhooks/apple", async (request, reply) => {
    const signedPayload = (request.body as { signedPayload?: unknown })
      ?.signedPayload;
    if (typeof signedPayload !== "string" || !signedPayload) {
      return reply.status(400).send({ error: "Missing signedPayload" });
    }
    try {
      return await services.subscription.handleAppleNotification(signedPayload);
    } catch (error) {
      request.log.error({ err: error }, "apple notification failed");
      return reply.status(500).send({ error: "Notification failed" });
    }
  });

  const partnerHmac = createPartnerHmacPreHandler(app.config);

  const syncIngestHandler = async (
    request: FastifyRequest,
    reply: FastifyReply,
  ) => {
    const body = syncEventEnvelopeSchema.parse(request.body);
    const result =
      await request.server.services!.integrationEventIngest.ingestBillingBabaEvent(
        body,
      );
    return reply.status(202).send({
      accepted: true,
      status: result.status,
    });
  };

  app.post(
    "/webhooks/billing-baba",
    { preHandler: partnerHmac },
    syncIngestHandler,
  );
  app.post(
    "/webhooks/billing-baba/catalog",
    { preHandler: partnerHmac },
    syncIngestHandler,
  );
  app.post(
    "/webhooks/billing-baba/orders",
    { preHandler: partnerHmac },
    async (request, reply) => {
      const body = bbOrderWebhookSchema.parse(request.body);
      const result =
        await request.server.services!.integrationOrderBridge.ingestOrderWebhook(
          body,
        );
      return reply.status(202).send(result);
    },
  );

  if (app.config.apiEnv !== "production") {
    app.post(
      "/webhooks/billing-baba/_self-check",
      { preHandler: partnerHmac },
      async (request) => ({
        accepted: true,
        integration_id: (request as { integrationId?: string }).integrationId,
      }),
    );
  }
}

export function verifyDevRelocateSecret(
  provided: string | undefined,
  expected: string,
) {
  if (!expected) {
    return true;
  }
  if (!provided) {
    return false;
  }
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  if (a.length !== b.length) {
    return false;
  }
  return timingSafeEqual(a, b);
}
