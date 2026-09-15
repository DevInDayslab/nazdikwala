import type { FastifyRequest } from "fastify";

export type UserRole =
  | "CUSTOMER"
  | "VENDOR"
  | "DELIVERY_PARTNER"
  | "ADMIN";

export interface AuthUser {
  id: string;
  phone: string | null;
  role: UserRole;
}

export interface AuthenticatedRequest extends FastifyRequest {
  user: AuthUser;
}
