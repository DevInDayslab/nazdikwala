import type { FastifyReply, FastifyRequest } from "fastify";

import type { AuthenticatedRequest } from "../types/auth.js";
import { forbidden, unauthorized } from "../utils/errors.js";

export async function requireCustomer(
  request: FastifyRequest,
  _reply: FastifyReply,
) {
  const user = (request as AuthenticatedRequest).user;
  if (!user) {
    throw unauthorized();
  }
  if (user.role !== "CUSTOMER") {
    throw forbidden("Customer account required");
  }
}
