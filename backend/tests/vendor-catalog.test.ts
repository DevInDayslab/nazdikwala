import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("vendor catalog API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  it("creates and lists vendor products", async () => {
    if (!hasDatabase) return;

    const phone = `98765${Date.now().toString().slice(-5)}`;
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    const { accessToken } = verifyResponse.json() as { accessToken: string };

    const vendorResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Catalog Test Shop",
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Test Area",
        vendorKind: "SHOP",
      },
    });
    expect(vendorResponse.statusCode).toBe(200);

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        name: "Test Tea",
        priceMinor: 1500,
        mrpMinor: 1500,
        description: "Strong chai",
        sectionName: "Snacks",
        isAvailable: true,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      id: string;
      name: string;
      priceMinor: number;
      mrpMinor: number;
      isAvailable: boolean;
    };
    expect(created.id).toBeTruthy();
    expect(created.name).toBe("Test Tea");
    expect(created.priceMinor).toBe(1500);
    expect(created.mrpMinor).toBe(1500);
    expect(created.isAvailable).toBe(true);

    const listResponse = await app.inject({
      method: "GET",
      url: "/v1/vendors/me/products",
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(listResponse.statusCode).toBe(200);
    const listBody = listResponse.json() as {
      data: Array<{ id: string; name: string }>;
    };
    expect(listBody.data.some((product) => product.id === created.id)).toBe(
      true,
    );
  });
});
