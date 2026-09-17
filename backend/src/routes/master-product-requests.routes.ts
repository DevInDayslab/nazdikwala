import type { FastifyInstance } from "fastify";

import { authenticate } from "../middleware/authenticate.js";
import { requireRoles } from "../middleware/authorize.js";
import { validateBody } from "../middleware/validate.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { createMasterProductRequestBodySchema } from "../validators/index.js";

export async function registerMasterProductRequestRoutes(app: FastifyInstance) {
  const services = app.services!;

  app.post(
    "/master-product-requests",
    {
      preHandler: [
        authenticate,
        requireRoles("VENDOR"),
        validateBody(createMasterProductRequestBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        name: string;
        description: string;
        mrpMinor: number;
        imageUrl?: string;
        categorySlug?: string;
      };
      return services.masterCatalog.createRequest(user.id, body);
    },
  );
}
