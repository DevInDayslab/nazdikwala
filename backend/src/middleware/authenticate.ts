import type { FastifyReply, FastifyRequest } from "fastify";

import { accountDisabled, unauthorized } from "../utils/errors.js";
import { verifyAccessToken } from "../utils/jwt.js";
import type { AuthenticatedRequest } from "../types/auth.js";

export async function authenticate(
  request: FastifyRequest,
  _reply: FastifyReply,
) {
  const header = request.headers.authorization;
  if (!header?.startsWith("Bearer ")) {
    throw unauthorized();
  }

  const token = header.slice("Bearer ".length).trim();
  const user = await verifyAccessToken(request.server.config, token);
  if (!user) {
    throw unauthorized("Invalid or expired token");
  }

  const repos = request.server.repos;
  if (repos) {
    const row = await repos.user.getById(user.id);
    if (!row) {
      throw unauthorized("Invalid or expired token");
    }
    if (!row.isActive && row.role !== "ADMIN") {
      throw accountDisabled();
    }
  }

  (request as AuthenticatedRequest).user = user;
}

export async function optionalAuthenticate(
  request: FastifyRequest,
  _reply: FastifyReply,
) {
  const header = request.headers.authorization;
  if (!header?.startsWith("Bearer ")) {
    return;
  }

  const token = header.slice("Bearer ".length).trim();
  const user = await verifyAccessToken(request.server.config, token);
  if (user) {
    (request as AuthenticatedRequest).user = user;
  }
}
