import Fastify, { type FastifyError } from "fastify";

import { sql } from "drizzle-orm";

import { getConfig } from "./config/index.js";
import { getDb } from "./db/index.js";

export function buildApp() {
  const config = getConfig();

  const app = Fastify({
    logger:
      config.nodeEnv === "test"
        ? false
        : {
            level: config.logLevel,
          },
  });

  app.decorate("config", config);

  app.setErrorHandler((error: FastifyError, request, reply) => {
    request.log.error({ err: error }, "request failed");

    const statusCode = error.statusCode ?? 500;

    void reply.status(statusCode).send({
      statusCode,
      error: statusCode >= 500 ? "Internal Server Error" : error.name,
      message:
        config.nodeEnv === "production" && statusCode >= 500
          ? "Internal Server Error"
          : error.message,
    });
  });

  if (config.databaseUrl) {
    const db = getDb(config.databaseUrl);
    if (db) {
      app.decorate("db", db);
    }
  }

  app.get("/health", async () => {
    const response: {
      status: string;
      environment?: string;
      database?: string;
    } = {
      status: "ok",
      environment: config.apiEnv,
    };

    if (app.db) {
      try {
        await app.db.execute(sql`select 1`);
        response.database = "connected";
      } catch {
        response.database = "error";
      }
    }

    return response;
  });

  return app;
}

declare module "fastify" {
  interface FastifyInstance {
    config: ReturnType<typeof getConfig>;
    db?: NonNullable<ReturnType<typeof getDb>>;
  }
}
