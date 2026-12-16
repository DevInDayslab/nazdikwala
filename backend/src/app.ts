import Fastify, { type FastifyError } from "fastify";
import cors from "@fastify/cors";
import { sql } from "drizzle-orm";
import { existsSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

import {
  getConfig,
  validateBillingBabaIntegrationConfig,
  validateProductionConfig,
} from "./config/index.js";
import { resolveAllowedCorsOrigin } from "./http/cors-origin.js";
import { getDb } from "./db/index.js";
import * as schema from "./db/schema/index.js";
import { createRepositories } from "./repositories/index.js";
import { createServices } from "./services/index.js";
import { registerBillingBabaIntegrationRoutes } from "./routes/billing-baba-integration.routes.js";
import {
  cachedVariant,
  imageSize,
  makeVariant,
} from "./http/image-variant.js";
import { registerHttpCache } from "./http/http-cache.js";
import { registerV1Routes } from "./routes/v1.routes.js";
import { registerBuySellRoutes } from "./routes/buy-sell.routes.js";
import { registerMasterProductRequestRoutes } from "./routes/master-product-requests.routes.js";
import {
  registerAdminRoutes,
  registerWebhookRoutes,
} from "./routes/admin.routes.js";
import { IntegrationAppError } from "./integrations/integration-app-error.js";
import { AccountDisabledError, AppError, IntegrationError } from "./utils/errors.js";

function publicErrorMessage(
  error: unknown,
  message: string,
  statusCode: number,
  nodeEnv: string,
) {
  if (statusCode < 500) {
    return message;
  }
  if (
    error instanceof IntegrationError ||
    error instanceof IntegrationAppError
  ) {
    return message;
  }
  if (nodeEnv === "production" || message.includes("Failed query:")) {
    return "Internal Server Error";
  }
  return message;
}

export function buildApp() {
  const config = getConfig();
  validateProductionConfig(config);
  validateBillingBabaIntegrationConfig(config);

  const app = Fastify({
    logger:
      config.nodeEnv === "test"
        ? false
        : {
            level: config.logLevel,
          },
    bodyLimit: 10 * 1024 * 1024,
  });

  app.decorate("config", config);

  app.addContentTypeParser(
    "application/json",
    { parseAs: "string" },
    (request, body, done) => {
      const text = typeof body === "string" ? body : Buffer.from(body).toString("utf8");
      request.rawBody = text;
      if (!text) {
        done(null, {});
        return;
      }
      try {
        done(null, JSON.parse(text) as unknown);
      } catch (error) {
        const err = error as Error & { statusCode?: number };
        err.statusCode = 400;
        done(err, undefined);
      }
    },
  );

  const binaryTypes = [
    "image/jpeg",
    "image/png",
    "image/webp",
    "image/heic",
    "image/heif",
    "video/mp4",
    "video/quicktime",
    "application/octet-stream",
  ];
  for (const type of binaryTypes) {
    app.addContentTypeParser(
      type,
      { parseAs: "buffer" },
      (_request, body, done) => {
        done(null, body);
      },
    );
  }

  app.setErrorHandler((error: FastifyError | AppError, request, reply) => {
    const statusCode =
      error instanceof AppError ? error.statusCode : (error.statusCode ?? 500);

    if (statusCode >= 500) {
      request.log.error({ err: error }, "request failed");
    }

    const payload: Record<string, unknown> = {
      statusCode,
      error: statusCode >= 500 ? "Internal Server Error" : error.name,
      message: publicErrorMessage(
        error,
        error.message,
        statusCode,
        config.nodeEnv,
      ),
    };
    if (error instanceof IntegrationError || error instanceof IntegrationAppError) {
      payload.code = error.code;
      payload.retryable = error.retryable;
    } else if (error instanceof AccountDisabledError) {
      payload.code = error.code;
    }
    void reply.status(statusCode).send(payload);
  });

  if (config.databaseUrl) {
    const db = getDb(config.databaseUrl);
    if (db) {
      app.decorate("db", db);
      app.decorate("schema", schema);
      const repos = createRepositories(db);
      app.decorate("repos", repos);
      app.decorate("services", createServices(repos, config, db));
    }
  }

  void app.register(cors, {
    origin: (origin, cb) => {
      if (!origin) {
        cb(null, true);
        return;
      }
      const allowed = resolveAllowedCorsOrigin(origin, config.corsOrigins);
      cb(null, allowed ?? false);
    },
    credentials: true,
    // @fastify/cors defaults to GET,HEAD,POST only — admin/vendor PATCH routes need PATCH.
    methods: ["GET", "HEAD", "PUT", "PATCH", "POST", "DELETE", "OPTIONS"],
  });

  registerHttpCache(app);

  app.addHook("onResponse", async (request, reply) => {
    if (reply.elapsedTime > 500) {
      request.log.warn(
        { route: request.routeOptions.url, ms: Math.round(reply.elapsedTime) },
        "slow request",
      );
    }
  });

  const staticRoot = resolve(
    dirname(fileURLToPath(import.meta.url)),
    "../static",
  );

  app.get("/static/:folder/:file", async (request, reply) => {
    const folder = String((request.params as { folder?: string }).folder ?? "");
    const file = String((request.params as { file?: string }).file ?? "");
    if (folder !== "master-catalog" && folder !== "categories") {
      return reply.status(404).send({ statusCode: 404, message: "Not found" });
    }
    if (!/^[a-z0-9.-]+\.png$/i.test(file)) {
      return reply.status(404).send({ statusCode: 404, message: "Not found" });
    }
    const fullPath = join(staticRoot, folder, file);
    if (!existsSync(fullPath)) {
      return reply.status(404).send({ statusCode: 404, message: "Not found" });
    }
    // Always WebP: the PNG originals are around 30 times larger, and older app
    // builds that send no size benefit too.
    const size = imageSize((request.query as { w?: string }).w) ?? 1440;
    const key = `static:${folder}/${file}:${size}`;
    const small =
      cachedVariant(key) ??
      (await makeVariant(key, await readFile(fullPath), size));
    // Public, so the CDN in front of the service answers repeat requests.
    return reply
      .header("cache-control", "public, max-age=86400")
      .type(small ? "image/webp" : "image/png")
      .send(small ?? (await readFile(fullPath)));
  });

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

  if (app.services) {
    void app.register(registerBillingBabaIntegrationRoutes, { prefix: "/v1" });
    void app.register(registerV1Routes, { prefix: "/v1" });
    void app.register(registerBuySellRoutes, { prefix: "/v1" });
    void app.register(registerMasterProductRequestRoutes, { prefix: "/v1" });
    void app.register(registerAdminRoutes, { prefix: "/v1" });
    void app.register(registerWebhookRoutes, { prefix: "/v1" });
    app.addHook("onReady", async () => {
      app.services!.integrationMaintenance.start();
      app.services!.integrationOutbox.startWorker();
    });
    app.addHook("onClose", async () => {
      app.services?.integrationMaintenance.stop();
      app.services?.integrationOutbox.stopWorker();
    });
  }

  return app;
}

declare module "fastify" {
  interface FastifyRequest {
    rawBody?: string;
  }
  interface FastifyInstance {
    config: ReturnType<typeof getConfig>;
    db?: NonNullable<ReturnType<typeof getDb>>;
    schema?: typeof schema;
    repos?: ReturnType<typeof createRepositories>;
    services?: ReturnType<typeof createServices>;
  }
}
