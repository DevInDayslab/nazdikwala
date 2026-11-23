import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { authenticate } from "../middleware/authenticate.js";
import { requireRoles } from "../middleware/authorize.js";
import { createPlatformHmacPreHandler } from "../integrations/platform-hmac.middleware.js";
import { PlatformSecretService } from "../integrations/platform-secret.service.js";
import { createPartnerHmacPreHandler } from "../integrations/partner-hmac.middleware.js";
import { validateBody, validateQuery } from "../middleware/validate.js";
import {
  catalogImportBodySchema,
  catalogImportCandidatesQuerySchema,
  partnerOrderFulfillmentBodySchema,
} from "../validators/billing-baba-integration.js";
import { requestPublicOrigin } from "../utils/integration-public-url.js";

export async function registerBillingBabaIntegrationRoutes(
  app: FastifyInstance,
) {
  const config = app.config;
  const platformHmac = createPlatformHmacPreHandler(config);
  const integrationService = app.services?.billingBabaIntegration ?? null;
  const partnerHmac =
    integrationService && config.integration
      ? createPartnerHmacPreHandler(integrationService)
      : null;

  app.post(
    "/integrations/billing-baba/platform/link-state",
    { preHandler: [platformHmac] },
    async (request, reply) => {
      const body = request.body as { nazdikwala_vendor_id?: string };
      const vendorId = body?.nazdikwala_vendor_id?.trim();
      if (!vendorId) {
        return reply.status(400).send({
          error: { code: "VALIDATION_ERROR", message: "nazdikwala_vendor_id required" },
        });
      }
      if (!integrationService) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration is not configured",
        });
      }
      const data = await integrationService.platformLinkState(vendorId);
      return reply.send({ data });
    },
  );

  app.post(
    "/integrations/billing-baba/platform/disconnect",
    { preHandler: [platformHmac] },
    async (request, reply) => {
      const body = request.body as {
        nazdikwala_vendor_id?: string;
        integration_id?: string;
      };
      const vendorId = body?.nazdikwala_vendor_id?.trim();
      const integrationId = body?.integration_id?.trim();
      if (!vendorId || !integrationId) {
        return reply.status(400).send({
          error: {
            code: "VALIDATION_ERROR",
            message: "nazdikwala_vendor_id and integration_id required",
          },
        });
      }
      if (!integrationService) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration is not configured",
        });
      }
      const data = await integrationService.platformDisconnect({
        nazdikwala_vendor_id: vendorId,
        integration_id: integrationId,
      });
      return reply.send({ data });
    },
  );

  app.post(
    "/integrations/billing-baba/platform/catalog-reconcile",
    { preHandler: [platformHmac] },
    async (request, reply) => {
      const body = request.body as { nazdikwala_vendor_id?: string };
      const vendorId = body?.nazdikwala_vendor_id?.trim();
      if (!vendorId) {
        return reply.status(400).send({
          error: {
            code: "VALIDATION_ERROR",
            message: "nazdikwala_vendor_id required",
          },
        });
      }
      const reconcile = app.services?.integrationReconcile;
      if (!reconcile) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration reconcile is not configured",
        });
      }
      const data = await reconcile.platformTriggerCatalogReconcile(vendorId);
      return reply.send({ data });
    },
  );

  app.post(
    "/integrations/billing-baba/platform/refresh-linked-business",
    { preHandler: [platformHmac] },
    async (request, reply) => {
      const body = request.body as { nazdikwala_vendor_id?: string };
      const vendorId = body?.nazdikwala_vendor_id?.trim();
      if (!vendorId) {
        return reply.status(400).send({
          error: { code: "VALIDATION_ERROR", message: "nazdikwala_vendor_id required" },
        });
      }
      if (!integrationService) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration is not configured",
        });
      }
      const data =
        await integrationService.platformRefreshLinkedBusinessDisplay(vendorId);
      return reply.send({ data });
    },
  );

  app.post(
    "/integrations/billing-baba/platform/vendor-display",
    { preHandler: [platformHmac] },
    async (request, reply) => {
      const body = request.body as { nazdikwala_vendor_id?: string };
      const vendorId = body?.nazdikwala_vendor_id?.trim();
      if (!vendorId) {
        return reply.status(400).send({
          error: { code: "VALIDATION_ERROR", message: "nazdikwala_vendor_id required" },
        });
      }
      if (!integrationService) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration is not configured",
        });
      }
      const data = await integrationService.vendorPublicDisplay(vendorId, {
        publicOrigin: requestPublicOrigin(request),
      });
      return reply.send({ data });
    },
  );

  app.post(
    "/integrations/billing-baba/platform/ping",
    { preHandler: [platformHmac] },
    async (request, reply) => {
      const body = request.body as { schema_version?: number } | undefined;
      return reply.send({
        data: {
          schema_version: body?.schema_version ?? 1,
          ok: true,
        },
      });
    },
  );

  const adminRotate = [authenticate, requireRoles("ADMIN")];

  app.post(
    "/integrations/billing-baba/platform-secret/inbound/rotate",
    { preHandler: adminRotate },
    async (_request, reply) => {
      const integration = config.integration;
      if (!integration) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration is not configured",
        });
      }
      const platform = new PlatformSecretService(
        integration,
        config.databaseUrl,
      );
      const rotated = await platform.rotateInboundBillingBabaSecret();
      return reply.send({
        data: {
          schema_version: 1,
          platform_secret: rotated.platform_secret,
          grace_expires_at: rotated.grace_expires_at,
          direction: "inbound",
          counterpart: "billing_baba",
        },
      });
    },
  );

  if (partnerHmac && integrationService) {
    const reconcile = app.services?.integrationReconcile;
    app.post(
      "/integrations/billing-baba/partner/ping",
      { preHandler: [partnerHmac] },
      async (_request, reply) => {
        return reply.send({
          data: integrationService.partnerPing(),
        });
      },
    );

    if (reconcile) {
      app.get(
        "/integrations/billing-baba/partner/catalog/import-candidates",
        {
          preHandler: [partnerHmac, validateQuery(catalogImportCandidatesQuerySchema)],
        },
        async (request, reply) => {
          const integrationId = (request as { integrationId?: string })
            .integrationId;
          if (!integrationId) {
            return reply.status(401).send({ message: "Unauthorized" });
          }
          const query = request.query as z.infer<
            typeof catalogImportCandidatesQuerySchema
          >;
          const data =
            await reconcile.listCatalogImportCandidatesForPartner(
              integrationId,
              { cursor: query.cursor, limit: query.limit },
            );
          return reply.send({ data });
        },
      );

      app.post(
        "/integrations/billing-baba/partner/catalog/import",
        {
          preHandler: [partnerHmac, validateBody(catalogImportBodySchema)],
        },
        async (request, reply) => {
          const integrationId = (request as { integrationId?: string })
            .integrationId;
          if (!integrationId) {
            return reply.status(401).send({ message: "Unauthorized" });
          }
          const body = request.body as z.infer<typeof catalogImportBodySchema>;
          const data = await reconcile.importCatalogProductsForPartner(
            integrationId,
            body,
          );
          return reply.send({ data });
        },
      );
    }

    const orderBridge = app.services?.integrationOrderBridge;
    const orderSvc = app.services?.order;
    const deliverySvc = app.services?.delivery;
  if (orderBridge && orderSvc && deliverySvc) {
      app.post(
        "/integrations/billing-baba/partner/orders/:orderId/fulfillment",
        {
          preHandler: [partnerHmac, validateBody(partnerOrderFulfillmentBodySchema)],
        },
        async (request, reply) => {
          const integrationId = (request as { integrationId?: string })
            .integrationId;
          if (!integrationId) {
            return reply.status(401).send({ message: "Unauthorized" });
          }
          const { orderId } = request.params as { orderId: string };
          const body = request.body as z.infer<
            typeof partnerOrderFulfillmentBodySchema
          >;
          const data = await orderBridge.applyPartnerFulfillment(
            integrationId,
            orderId,
            {
              to_status: body.to_status,
              assign_platform_delivery: body.assign_platform_delivery,
            },
            { order: orderSvc, delivery: deliverySvc },
          );
          return reply.send({ data });
        },
      );
    }
  }

  app.post(
    "/integrations/billing-baba/outbox/requeue-peer-not-ready",
    { preHandler: adminRotate },
    async (_request, reply) => {
      const outbox = app.services?.integrationOutbox;
      if (!outbox) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration outbox is not configured",
        });
      }
      const result = await outbox.requeuePeerNotReadyDeliveries();
      return reply.send({
        data: {
          schema_version: 1,
          requeued: result.requeued,
        },
      });
    },
  );

  app.post(
    "/integrations/billing-baba/platform-secret/outbound/rotate",
    { preHandler: adminRotate },
    async (_request, reply) => {
      const integration = config.integration;
      if (!integration) {
        return reply.status(503).send({
          statusCode: 503,
          message: "Integration is not configured",
        });
      }
      const platform = new PlatformSecretService(
        integration,
        config.databaseUrl,
      );
      const rotated = await platform.rotateOutboundToBillingBabaSecret();
      return reply.send({
        data: {
          schema_version: 1,
          platform_secret: rotated.platform_secret,
          grace_expires_at: rotated.grace_expires_at,
          direction: "outbound",
          counterpart: "billing_baba",
        },
      });
    },
  );
}
