import type { FastifyInstance } from "fastify";
import { z } from "zod";

import { authenticate, optionalAuthenticate } from "../middleware/authenticate.js";
import { validateBody, validateParams, validateQuery } from "../middleware/validate.js";
import { LISTING_CATEGORIES, LISTING_CONDITIONS } from "../services/listing.service.js";
import type { AuthenticatedRequest } from "../types/auth.js";

const feedQuery = z.object({
  category: z.enum(LISTING_CATEGORIES).optional(),
  /** Comma separated, e.g. "New,Like New". */
  conditions: z.string().max(60).optional(),
  q: z.string().trim().max(80).optional(),
  minPrice: z.coerce.number().int().min(0).optional(),
  maxPrice: z.coerce.number().int().min(0).optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radiusKm: z.coerce.number().positive().max(500).optional(),
  sort: z.enum(["nearby", "recent", "price_asc", "price_desc"]).default("nearby"),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  offset: z.coerce.number().int().min(0).default(0),
});

const listingBody = z.object({
  title: z.string().trim().min(3).max(80),
  description: z.string().trim().min(10).max(1000),
  category: z.enum(LISTING_CATEGORIES),
  condition: z.enum(LISTING_CONDITIONS),
  price: z.number().int().min(0).max(100_000_000),
  isFree: z.boolean().optional(),
  images: z.array(z.string().min(1).max(2048)).min(1).max(4),
  locality: z.string().trim().min(2).max(120),
  pincode: z.string().trim().max(10).optional(),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
});
const listingPatch = listingBody.partial().extend({ action: z.enum(["sold", "relist"]).optional() });

const idParams = z.object({ id: z.string().uuid() });
const codeParams = z.object({ idOrCode: z.string().min(8).max(36) });
const userParams = z.object({ userId: z.string().uuid() });
const startBody = z.object({ listingId: z.string().uuid() });
const reportBody = z
  .object({
    listingId: z.string().uuid().optional(),
    conversationId: z.string().uuid().optional(),
    reason: z.enum(["fraud", "fake_listing", "harassment", "other"]),
    details: z.string().trim().max(2000).optional(),
  })
  .refine((body) => body.listingId || body.conversationId, "Nothing to report");

export async function registerBuySellRoutes(app: FastifyInstance) {
  const services = app.services!;
  const userId = (request: unknown) => (request as AuthenticatedRequest).user.id;
  const viewerId = (request: unknown) =>
    (request as Partial<AuthenticatedRequest>).user?.id;

  app.get(
    "/listings",
    { preHandler: [optionalAuthenticate, validateQuery(feedQuery)] },
    async (request) => ({
      data: await services.listing.feed({
        ...(request.query as z.infer<typeof feedQuery>),
        conditions: (request.query as z.infer<typeof feedQuery>).conditions?.split(","),
        viewerId: viewerId(request),
      }),
    }),
  );

  app.get(
    "/listings/:idOrCode",
    { preHandler: [optionalAuthenticate, validateParams(codeParams)] },
    async (request) =>
      services.listing.get((request.params as { idOrCode: string }).idOrCode, viewerId(request)),
  );

  app.get("/me/listings", { preHandler: [authenticate] }, async (request) => ({
    data: await services.listing.listMine(userId(request)),
  }));

  app.get("/marketplace/me", { preHandler: [authenticate] }, async (request) =>
    services.listing.myStatus(userId(request)),
  );

  app.post("/marketplace/terms/accept", { preHandler: [authenticate] }, async (request) =>
    services.listing.acceptTerms(userId(request)),
  );

  app.post(
    "/listings",
    { preHandler: [authenticate, validateBody(listingBody)] },
    async (request) =>
      services.listing.create(userId(request), request.body as z.infer<typeof listingBody>),
  );

  app.patch(
    "/listings/:id",
    { preHandler: [authenticate, validateParams(idParams), validateBody(listingPatch)] },
    async (request) =>
      services.listing.update(
        userId(request),
        (request.params as { id: string }).id,
        request.body as z.infer<typeof listingPatch>,
      ),
  );

  app.delete(
    "/listings/:id",
    { preHandler: [authenticate, validateParams(idParams)] },
    async (request) =>
      services.listing.remove(userId(request), (request.params as { id: string }).id),
  );

  app.post(
    "/p2p-chats/start",
    { preHandler: [authenticate, validateBody(startBody)] },
    async (request) =>
      services.p2pChat.start(userId(request), (request.body as z.infer<typeof startBody>).listingId),
  );

  app.get("/me/blocked-users", { preHandler: [authenticate] }, async (request) => ({
    data: await services.safety.listBlocked(userId(request)),
  }));

  app.post(
    "/users/:userId/block",
    { preHandler: [authenticate, validateParams(userParams)] },
    async (request) =>
      services.safety.block(userId(request), (request.params as { userId: string }).userId),
  );

  app.delete(
    "/users/:userId/block",
    { preHandler: [authenticate, validateParams(userParams)] },
    async (request) =>
      services.safety.unblock(userId(request), (request.params as { userId: string }).userId),
  );

  app.post(
    "/marketplace/reports",
    { preHandler: [authenticate, validateBody(reportBody)] },
    async (request) =>
      services.safety.report(userId(request), request.body as z.infer<typeof reportBody>),
  );
}
