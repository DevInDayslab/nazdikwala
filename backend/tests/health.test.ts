import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("health endpoint", () => {
  let app: FastifyInstance;

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";

    // Keep DATABASE_URL intact so concurrently loaded test files still hit
    // the database. Health remains valid with or without a DB connection.
    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  it("returns ok status", async () => {
    const response = await app.inject({
      method: "GET",
      url: "/health",
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as {
      status: string;
      environment: string;
      database?: string;
    };

    expect(body.status).toBe("ok");
    expect(body.environment).toBe("local");
    if (body.database) {
      expect(body.database).toBe("connected");
    }
  });

  it("serves bundled category images", async () => {
    const response = await app.inject({
      method: "GET",
      url: "/static/categories/grocery-kirana.png",
    });
    expect(response.statusCode).toBe(200);
    expect(String(response.headers["content-type"])).toContain("image/webp");
    expect(response.rawPayload.length).toBeGreaterThan(1000);
  });
});
