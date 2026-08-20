import type { FastifyReply, FastifyRequest } from "fastify";

import type { AuthenticatedRequest } from "../types/auth.js";
import { forbidden } from "../utils/errors.js";

export function requireRoles(...roles: AuthenticatedRequest["user"]["role"][]) {
  return async (request: FastifyRequest, _reply: FastifyReply) => {
    const user = (request as AuthenticatedRequest).user;
    if (!roles.includes(user.role)) {
      throw forbidden();
    }
  };
}
