import { randomUUID } from "node:crypto";
import { buildApp } from "../src/app.js";

process.env.NODE_ENV ??= "test";
process.env.API_ENV ??= "local";
process.env.MSG91_AUTH_KEY ??= "test-msg91-key";

const phone = `98765${Date.now().toString().slice(-5)}`;
const app = buildApp();
await app.ready();
try {
  const verify = await app.inject({
    method: "POST",
    url: "/v1/auth/vendor/otp/verify",
    payload: { phone, otp: "123456" },
  });
  if (verify.statusCode !== 200) {
    throw new Error(`vendor otp failed: ${verify.statusCode} ${verify.body}`);
  }
  const token = (verify.json() as { accessToken: string }).accessToken;
  const vendorRes = await app.inject({
    method: "POST",
    url: "/v1/vendors",
    headers: { authorization: `Bearer ${token}` },
    payload: {
      name: `Acceptance ${randomUUID().slice(0, 8)}`,
      latitude: 23.25,
      longitude: 77.41,
      locality: "Acceptance",
      vendorKind: "SHOP",
      supportsDelivery: true,
      deliveryFee: 20,
      upiId: "accept@upi",
    },
  });
  if (vendorRes.statusCode !== 200) {
    throw new Error(`vendor create failed: ${vendorRes.statusCode} ${vendorRes.body}`);
  }
  console.log(`NAZDIKWALA_E2E_VENDOR_JWT=${token}`);
  // ponytail: fastify.close() can block if pooled PG sessions linger; acceptance only needs stdout JWT.
  process.exit(0);
} finally {
  await app.close();
}
