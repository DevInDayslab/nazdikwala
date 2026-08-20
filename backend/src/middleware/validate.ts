import type { FastifyReply, FastifyRequest } from "fastify";
import { ZodError, type ZodType } from "zod";

import { badRequest } from "../utils/errors.js";

export function validateBody<T>(schema: ZodType<T>) {
  return async (request: FastifyRequest, _reply: FastifyReply) => {
    try {
      request.body = schema.parse(request.body);
    } catch (error) {
      if (error instanceof ZodError) {
        throw badRequest(
          error.issues.map((issue) => issue.message).join("; "),
        );
      }
      throw error;
    }
  };
}

export function validateQuery<T>(schema: ZodType<T>) {
  return async (request: FastifyRequest, _reply: FastifyReply) => {
    try {
      request.query = schema.parse(request.query);
    } catch (error) {
      if (error instanceof ZodError) {
        throw badRequest(
          error.issues.map((issue) => issue.message).join("; "),
        );
      }
      throw error;
    }
  };
}

export function validateParams<T>(schema: ZodType<T>) {
  return async (request: FastifyRequest, _reply: FastifyReply) => {
    try {
      request.params = schema.parse(request.params);
    } catch (error) {
      if (error instanceof ZodError) {
        throw badRequest(
          error.issues.map((issue) => issue.message).join("; "),
        );
      }
      throw error;
    }
  };
}
