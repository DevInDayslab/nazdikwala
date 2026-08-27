import type { FastifyInstance } from "fastify";
import { timingSafeEqual } from "node:crypto";

import { authenticate } from "../middleware/authenticate.js";
import { requireRoles } from "../middleware/authorize.js";
import { validateBody, validateParams } from "../middleware/validate.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { badRequest } from "../utils/errors.js";
import {
  adminVendorVerificationBodySchema,
  adminDisputeResolveBodySchema,
  authLoginBodySchema,
  orderIdParamsSchema,
  reportCreateBodySchema,
  reportIdParamsSchema,
  reportResolveBodySchema,
  vendorIdParamsSchema,
} from "../validators/index.js";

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

  app.get(
    "/admin/dashboard",
    { preHandler: [authenticate, requireRoles("ADMIN")] },
    async () => services.admin.getDashboard(),
  );

  app.get(
    "/admin/vendors/pending",
    { preHandler: [authenticate, requireRoles("ADMIN")] },
    async () => ({ data: await services.admin.listPendingVendors() }),
  );

  app.post(
    "/admin/vendors/:vendorId/verification",
    {
      preHandler: [
        authenticate,
        requireRoles("ADMIN"),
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

  app.get(
    "/admin/reports",
    { preHandler: [authenticate, requireRoles("ADMIN")] },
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
        authenticate,
        requireRoles("ADMIN"),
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

  app.get(
    "/admin/orders/disputed",
    { preHandler: [authenticate, requireRoles("ADMIN")] },
    async () => ({ data: await services.admin.listDisputedOrders() }),
  );

  app.post(
    "/admin/orders/:orderId/dispute/resolve",
    {
      preHandler: [
        authenticate,
        requireRoles("ADMIN"),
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
      return services.admin.resolveDisputedOrder(orderId, body.resolution, body.notes);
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
