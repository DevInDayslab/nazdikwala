import type { FastifyInstance } from "fastify";
import { timingSafeEqual } from "node:crypto";

import { authenticate } from "../middleware/authenticate.js";
import { requireRoles } from "../middleware/authorize.js";
import { validateBody, validateParams, validateQuery } from "../middleware/validate.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { badRequest } from "../utils/errors.js";
import {
  adminAdCampaignStatusBodySchema,
  adminCategoryUpsertBodySchema,
  adminCouponCreateBodySchema,
  adminDeliveryPartnerUpdateBodySchema,
  adminDisputeResolveBodySchema,
  adminRefundBodySchema,
  adminJobStatusBodySchema,
  reportResolveBodySchema,
  adminListQuerySchema,
  adminMasterProductUpsertBodySchema,
  adminNotificationSendBodySchema,
  adminNotificationsListQuerySchema,
  adminSettingUpdateBodySchema,
  adminUserBlockBodySchema,
  adminVendorVerificationBodySchema,
  adminPasswordLoginBodySchema,
  authLoginBodySchema,
  couponIdParamsSchema,
  deliveryPartnerIdParamsSchema,
  jobIdParamsSchema,
  orderIdParamsSchema,
  reportIdParamsSchema,
  userIdParamsSchema,
  vendorIdParamsSchema,
  adCampaignIdParamsSchema,
} from "../validators/index.js";

const adminAuth = [authenticate, requireRoles("ADMIN")];

function adminUser(request: AuthenticatedRequest) {
  return request.user;
}

export async function registerAdminRoutes(app: FastifyInstance) {
  const services = app.services!;

  app.post(
    "/admin/auth/login",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.admin.loginWithMsg91(body.access_token, body.phone);
    },
  );

  app.post(
    "/admin/auth/password-login",
    { preHandler: validateBody(adminPasswordLoginBodySchema) },
    async (request) => {
      const body = request.body as { phone: string; password: string };
      return services.admin.loginWithPassword(body.phone, body.password);
    },
  );

  app.get("/admin/dashboard", { preHandler: adminAuth }, async () =>
    services.admin.getDashboard(),
  );

  app.get(
    "/admin/users",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listUsers(query);
    },
  );

  app.get(
    "/admin/users/:userId",
    { preHandler: [...adminAuth, validateParams(userIdParamsSchema)] },
    async (request) => {
      const { userId } = request.params as { userId: string };
      return services.admin.getUser(userId);
    },
  );

  app.post(
    "/admin/users/:userId/block",
    {
      preHandler: [
        ...adminAuth,
        validateParams(userIdParamsSchema),
        validateBody(adminUserBlockBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { userId } = request.params as { userId: string };
      const body = request.body as { isActive: boolean };
      return services.admin.setUserActive(user.id, userId, body.isActive);
    },
  );

  app.get(
    "/admin/vendors",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listVendors(query);
    },
  );

  app.get("/admin/vendors/pending", { preHandler: adminAuth }, async () => ({
    data: await services.admin.listPendingVendors(),
  }));

  app.get(
    "/admin/vendors/:vendorId",
    { preHandler: [...adminAuth, validateParams(vendorIdParamsSchema)] },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      return services.admin.getVendor(vendorId);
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
      const user = adminUser(request as AuthenticatedRequest);
      const { vendorId } = request.params as { vendorId: string };
      const body = request.body as {
        status: "VERIFIED" | "REJECTED" | "SUSPENDED";
        notes?: string;
      };
      return services.admin.updateVendorVerification(
        user.id,
        vendorId,
        body.status,
        body.notes,
      );
    },
  );

  app.get(
    "/admin/delivery-partners",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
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

  app.patch(
    "/admin/delivery-partners/:partnerId",
    {
      preHandler: [
        ...adminAuth,
        validateParams(deliveryPartnerIdParamsSchema),
        validateBody(adminDeliveryPartnerUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { partnerId } = request.params as { partnerId: string };
      return services.admin.updateDeliveryPartner(
        user.id,
        partnerId,
        request.body as Parameters<typeof services.admin.updateDeliveryPartner>[2],
      );
    },
  );

  app.get(
    "/admin/orders",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listOrders(query);
    },
  );

  app.get(
    "/admin/orders/:orderId",
    { preHandler: [...adminAuth, validateParams(orderIdParamsSchema)] },
    async (request) => {
      const { orderId } = request.params as { orderId: string };
      return services.admin.getOrder(orderId);
    },
  );

  app.get("/admin/orders/disputed", { preHandler: adminAuth }, async () => ({
    data: await services.admin.listDisputedOrders(),
  }));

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
      const user = adminUser(request as AuthenticatedRequest);
      const { orderId } = request.params as { orderId: string };
      const body = request.body as {
        resolution: "confirm_payment" | "cancel_order";
        notes?: string;
      };
      return services.admin.resolveDisputedOrder(
        user.id,
        orderId,
        body.resolution,
        body.notes,
      );
    },
  );

  app.post(
    "/admin/orders/:orderId/refund",
    {
      preHandler: [
        ...adminAuth,
        validateParams(orderIdParamsSchema),
        validateBody(adminRefundBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { reason?: string };
      return services.admin.initiateRefund(user.id, orderId, body.reason);
    },
  );

  app.get(
    "/admin/payments",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listPayments(query);
    },
  );

  app.get(
    "/admin/payments/events",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listPaymentEvents(query);
    },
  );

  app.get(
    "/admin/refunds",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listRefunds(query);
    },
  );

  app.get("/admin/reports", { preHandler: adminAuth }, async (request) => {
    const status = (request.query as { status?: string }).status as
      | "PENDING"
      | "REVIEWING"
      | "RESOLVED"
      | "DISMISSED"
      | undefined;
    return { data: await services.admin.listReports(status) };
  });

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
      const user = adminUser(request as AuthenticatedRequest);
      const { reportId } = request.params as { reportId: string };
      const body = request.body as {
        status: "REVIEWING" | "RESOLVED" | "DISMISSED";
        adminNotes?: string;
      };
      return services.admin.resolveReport(
        user.id,
        reportId,
        body.status,
        body.adminNotes,
      );
    },
  );

  app.get(
    "/admin/ads/campaigns",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listAdCampaigns(query);
    },
  );

  app.post(
    "/admin/ads/campaigns/:campaignId/status",
    {
      preHandler: [
        ...adminAuth,
        validateParams(adCampaignIdParamsSchema),
        validateBody(adminAdCampaignStatusBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { campaignId } = request.params as { campaignId: string };
      const body = request.body as {
        status: "DRAFT" | "PENDING" | "ACTIVE" | "PAUSED" | "COMPLETED";
      };
      return services.admin.updateAdCampaignStatus(
        user.id,
        campaignId,
        body.status,
      );
    },
  );

  app.get(
    "/admin/coupons",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listCoupons(query);
    },
  );

  app.post(
    "/admin/coupons",
    {
      preHandler: [...adminAuth, validateBody(adminCouponCreateBodySchema)],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      return services.admin.createPlatformCoupon(
        user.id,
        request.body as Parameters<typeof services.admin.createPlatformCoupon>[1],
      );
    },
  );

  app.post(
    "/admin/coupons/:couponId/active",
    {
      preHandler: [
        ...adminAuth,
        validateParams(couponIdParamsSchema),
        validateBody(adminUserBlockBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { couponId } = request.params as { couponId: string };
      const body = request.body as { isActive: boolean };
      return services.admin.setCouponActive(user.id, couponId, body.isActive);
    },
  );

  app.get(
    "/admin/master-products",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listMasterProducts(query);
    },
  );

  app.post(
    "/admin/master-products",
    {
      preHandler: [...adminAuth, validateBody(adminMasterProductUpsertBodySchema)],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      return services.admin.upsertMasterProduct(
        user.id,
        request.body as Parameters<typeof services.admin.upsertMasterProduct>[1],
      );
    },
  );

  app.get("/admin/categories", { preHandler: adminAuth }, async () => ({
    data: await services.admin.listCategories(),
  }));

  app.post(
    "/admin/categories",
    {
      preHandler: [...adminAuth, validateBody(adminCategoryUpsertBodySchema)],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      return services.admin.upsertCategory(
        user.id,
        request.body as Parameters<typeof services.admin.upsertCategory>[1],
      );
    },
  );

  app.get(
    "/admin/jobs",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listJobs(query);
    },
  );

  app.post(
    "/admin/jobs/:jobId/status",
    {
      preHandler: [
        ...adminAuth,
        validateParams(jobIdParamsSchema),
        validateBody(adminJobStatusBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { jobId } = request.params as { jobId: string };
      const body = request.body as { status: "ACTIVE" | "PAUSED" | "FILLED" | "EXPIRED" };
      return services.admin.updateJobStatus(user.id, jobId, body.status);
    },
  );

  app.get(
    "/admin/services",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listServices(query);
    },
  );

  app.get(
    "/admin/whatsapp/events",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listWhatsAppEvents(query);
    },
  );

  app.get("/admin/settings", { preHandler: adminAuth }, async () => ({
    data: await services.admin.listSettings(),
  }));

  app.put(
    "/admin/settings/:key",
    {
      preHandler: [
        ...adminAuth,
        validateBody(adminSettingUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const { key } = request.params as { key: string };
      const body = request.body as { value: unknown; description?: string };
      return services.admin.updateSetting(
        user.id,
        key,
        body.value,
        body.description,
      );
    },
  );

  app.get(
    "/admin/audit-logs",
    { preHandler: [...adminAuth, validateQuery(adminListQuerySchema)] },
    async (request) => {
      const query = adminListQuerySchema.parse(request.query ?? {});
      return services.admin.listAuditLogs(query);
    },
  );

  app.get(
    "/admin/notifications/stats",
    { preHandler: adminAuth },
    async () => services.adminNotification.getStats(),
  );

  app.get(
    "/admin/notifications/campaigns",
    {
      preHandler: [
        ...adminAuth,
        validateQuery(adminNotificationsListQuerySchema),
      ],
    },
    async (request) => {
      const query = adminNotificationsListQuerySchema.parse(
        request.query ?? {},
      );
      return services.adminNotification.listCampaigns(query);
    },
  );

  app.post(
    "/admin/notifications/send",
    {
      preHandler: [
        ...adminAuth,
        validateBody(adminNotificationSendBodySchema),
      ],
    },
    async (request) => {
      const user = adminUser(request as AuthenticatedRequest);
      const body = request.body as {
        title: string;
        body: string;
        type:
          | "ORDER_UPDATE"
          | "RESTOCK"
          | "PROMOTION"
          | "JOB"
          | "BOOKING"
          | "SYSTEM";
        target: "ALL_CUSTOMERS" | "ALL_VENDORS" | "SELECTED_USERS";
        userIds?: string[];
        payload?: Record<string, unknown>;
        idempotencyKey?: string;
      };
      return services.adminNotification.sendCampaign(user.id, body);
    },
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
    const rawBody = JSON.stringify(request.body ?? {});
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
    const rawBody =
      typeof request.body === "string"
        ? request.body
        : JSON.stringify(request.body ?? {});
    const signature = request.headers["x-razorpay-signature"] as
      | string
      | undefined;

    try {
      const result = await services.payment.processRazorpayWebhook(
        rawBody,
        signature,
      );
      return result;
    } catch (error) {
      request.log.error({ err: error }, "razorpay webhook failed");
      return reply.status(400).send({ error: "Webhook processing failed" });
    }
  });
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
