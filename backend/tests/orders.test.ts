import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { createHmac } from "node:crypto";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("orders API", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  let discoveryLat = Number.parseFloat(process.env.SEED_LAT ?? "23.2599");
  let discoveryLng = Number.parseFloat(process.env.SEED_LNG ?? "77.4126");

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";

    app = buildApp();
    await app.ready();

    if (hasDatabase && app.repos) {
      const vendors = await app.repos.vendor.discoverCandidates({
        minLat: -90,
        maxLat: 90,
        minLng: -180,
        maxLng: 180,
      });
      const anchor =
        vendors.find((vendor) => vendor.name === "Punjabi Dhaba") ??
        vendors[0];
      if (anchor?.latitude && anchor?.longitude) {
        discoveryLat = Number(anchor.latitude);
        discoveryLng = Number(anchor.longitude);
      }
    }
  });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    await app.close();
  });

  async function loginCustomer(phoneSuffix: string) {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({
          message: `9198765${phoneSuffix}`,
          type: "success",
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `test-token-${phoneSuffix}`,
        phone: `98765${phoneSuffix}`,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    const body = loginResponse.json() as { accessToken: string };
    globalThis.fetch = originalFetch;
    return body.accessToken;
  }

  it(
    "creates order with revalidated prices and vendor acceptance window",
    async () => {
      if (!hasDatabase) return;

      const token = await loginCustomer("43210");
      const discovery = await app.inject({
        method: "GET",
        url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
      });
      const shop = (
        discovery.json() as {
          vendors: Array<{ id: string; name: string }>;
        }
      ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
      expect(shop).toBeTruthy();

      const catalogue = await app.inject({
        method: "GET",
        url: `/v1/vendors/${shop!.id}/catalogue`,
      });
      const product = (
        catalogue.json() as {
          products: Array<{ id: string }>;
        }
      ).products[0];
      expect(product).toBeTruthy();

      const cartPut = await app.inject({
        method: "PUT",
        url: "/v1/cart",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          vendorId: shop!.id,
          items: [{ productId: product!.id, quantity: 1 }],
        },
      });
      expect(cartPut.statusCode).toBe(200);

      const addressResponse = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          label: "Home",
          addressLine: "12 MP Nagar",
          city: "Bhopal",
          postalCode: "462011",
        },
      });
      expect(addressResponse.statusCode).toBe(200);
      const addressId = (addressResponse.json() as { id: string }).id;

      const createResponse = await app.inject({
        method: "POST",
        url: "/v1/orders",
        headers: {
          authorization: `Bearer ${token}`,
          "idempotency-key": `order-test-${Date.now()}`,
        },
        payload: {
          vendorId: shop!.id,
          fulfillmentType: "VENDOR_DELIVERY",
          paymentMode: "DIRECT_UPI",
          customerAddressId: addressId,
        },
      });
      expect(createResponse.statusCode).toBe(200);
      const created = createResponse.json() as {
        order: {
          id: string;
          orderStatus: string;
          paymentMode: string;
          expiresAt: string | null;
          bill: { deliveryFeeMinor: number; subtotalMinor: number };
          actions: string[];
        };
        actions: string[];
      };
      expect(created.order.orderStatus).toBe("PENDING_VENDOR_ACCEPTANCE");
      expect(created.order.expiresAt).toBeTruthy();
      expect(created.order.bill.deliveryFeeMinor).toBeGreaterThan(0);
      expect(created.actions).toContain("await_vendor_acceptance");

      const orderId = created.order.id;

      const upiBeforeAccept = await app.inject({
        method: "POST",
        url: "/v1/payments/direct-upi/instructions",
        headers: { authorization: `Bearer ${token}` },
        payload: { orderId },
      });
      expect(upiBeforeAccept.statusCode).toBe(422);

      const acceptResponse = await app.inject({
        method: "POST",
        url: `/v1/vendors/${shop!.id}/orders/${orderId}/accept`,
        headers: { authorization: `Bearer ${token}` },
      });
      expect(acceptResponse.statusCode).toBe(200);

      const upiAfterAccept = await app.inject({
        method: "POST",
        url: "/v1/payments/direct-upi/instructions",
        headers: { authorization: `Bearer ${token}` },
        payload: { orderId },
      });
      expect(upiAfterAccept.statusCode).toBe(200);
      const upiBody = upiAfterAccept.json() as {
        deepLink: string;
        upiId: string;
        amount: string;
      };
      expect(upiBody.deepLink.startsWith("upi://pay?")).toBe(true);
      expect(upiBody.deepLink).toContain(`pa=${encodeURIComponent(upiBody.upiId)}`);
      expect(upiBody.deepLink).toContain("cu=INR");

      const markPaid = await app.inject({
        method: "POST",
        url: `/v1/orders/${orderId}/payment-confirmations`,
        headers: { authorization: `Bearer ${token}` },
        payload: { role: "customer" },
      });
      expect(markPaid.statusCode).toBe(200);
      expect((markPaid.json() as { status: string }).status).toBe(
        "CUSTOMER_MARKED_PAID",
      );

      const orderAfterPaid = await app.inject({
        method: "GET",
        url: `/v1/orders/${orderId}`,
        headers: { authorization: `Bearer ${token}` },
      });
      expect(orderAfterPaid.statusCode).toBe(200);
      expect(
        (orderAfterPaid.json() as { paymentStatus: string }).paymentStatus,
      ).toBe("CUSTOMER_MARKED_PAID");

      const vendorConfirm = await app.inject({
        method: "POST",
        url: `/v1/orders/${orderId}/payment-confirmations`,
        headers: { authorization: `Bearer ${token}` },
        payload: { role: "vendor", vendorId: shop!.id },
      });
      expect(vendorConfirm.statusCode).toBe(200);
      expect((vendorConfirm.json() as { status: string }).status).toBe(
        "VENDOR_PAYMENT_CONFIRMED",
      );

      const packing = await app.inject({
        method: "POST",
        url: `/v1/vendors/${shop!.id}/orders/${orderId}/status`,
        headers: { authorization: `Bearer ${token}` },
        payload: { toStatus: "PACKING" },
      });
      expect(packing.statusCode).toBe(200);
    },
    60000,
  );

  it(
    "lets the vendor set a per-order delivery fee and returns shop distance",
    async () => {
      if (!hasDatabase) return;

      const token = await loginCustomer("43310");
      const discovery = await app.inject({
        method: "GET",
        url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
      });
      const shop = (
        discovery.json() as {
          vendors: Array<{
            id: string;
            name: string;
            latitude: number;
            longitude: number;
          }>;
        }
      ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
      expect(shop).toBeTruthy();

      const catalogue = await app.inject({
        method: "GET",
        url: `/v1/vendors/${shop!.id}/catalogue`,
      });
      const product = (
        catalogue.json() as {
          products: Array<{ id: string }>;
        }
      ).products[0];
      expect(product).toBeTruthy();

      const cartPut = await app.inject({
        method: "PUT",
        url: "/v1/cart",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          vendorId: shop!.id,
          items: [{ productId: product!.id, quantity: 1 }],
        },
      });
      expect(cartPut.statusCode).toBe(200);

      const addressResponse = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          label: "Home",
          addressLine: "12 MP Nagar",
          city: "Bhopal",
          postalCode: "462011",
          latitude: shop!.latitude + 0.009,
          longitude: shop!.longitude,
        },
      });
      expect(addressResponse.statusCode).toBe(200);
      const addressId = (addressResponse.json() as { id: string }).id;

      const createResponse = await app.inject({
        method: "POST",
        url: "/v1/orders",
        headers: {
          authorization: `Bearer ${token}`,
          "idempotency-key": `order-fee-${Date.now()}`,
        },
        payload: {
          vendorId: shop!.id,
          fulfillmentType: "VENDOR_DELIVERY",
          paymentMode: "DIRECT_UPI",
          customerAddressId: addressId,
        },
      });
      expect(createResponse.statusCode).toBe(200);
      const created = createResponse.json() as {
        order: {
          id: string;
          distance: string | null;
          distanceMeters: number | null;
          bill: {
            deliveryFeeMinor: number;
            subtotalMinor: number;
            totalAmountMinor: number;
          };
        };
      };
      expect(created.order.distanceMeters).toBeGreaterThan(900);
      expect(created.order.distance).toBeTruthy();
      const defaultFee = created.order.bill.deliveryFeeMinor;
      expect(defaultFee).toBeGreaterThan(0);

      const customFeeMinor = 9900;
      const acceptResponse = await app.inject({
        method: "POST",
        url: `/v1/vendors/${shop!.id}/orders/${created.order.id}/accept`,
        headers: { authorization: `Bearer ${token}` },
        payload: { deliveryFeeMinor: customFeeMinor },
      });
      expect(acceptResponse.statusCode).toBe(200);
      const accepted = acceptResponse.json() as {
        orderStatus: string;
        distance: string | null;
        bill: {
          deliveryFeeMinor: number;
          subtotalMinor: number;
          totalAmountMinor: number;
        };
      };
      expect(accepted.orderStatus).toBe("CONFIRMED");
      expect(accepted.bill.deliveryFeeMinor).toBe(customFeeMinor);
      expect(accepted.bill.totalAmountMinor).toBe(
        created.order.bill.totalAmountMinor - defaultFee + customFeeMinor,
      );
      expect(accepted.distance).toBeTruthy();

      const overCap = await app.inject({
        method: "POST",
        url: `/v1/vendors/${shop!.id}/orders/${created.order.id}/accept`,
        headers: { authorization: `Bearer ${token}` },
        payload: { deliveryFeeMinor: 50001 },
      });
      expect(overCap.statusCode).toBe(400);
    },
    60000,
  );

  it("rejects service provider orders", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43211");
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000&vendorKind=SERVICE_PROVIDER`,
    });
    const provider = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Style Studio");
    expect(provider).toBeTruthy();

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: provider!.id,
        fulfillmentType: "SELF_PICKUP",
        paymentMode: "COD",
      },
    });
    expect(createResponse.statusCode).toBe(403);
  });

  it("cancels a pending order for the customer", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43212");
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const cartPut = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shop!.id,
        items: [{ productId: product!.id, quantity: 1 }],
      },
    });
    expect(cartPut.statusCode).toBe(200);

    const addressResponse = await app.inject({
      method: "POST",
      url: "/v1/me/addresses",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        label: "Home",
        addressLine: "12 MP Nagar",
        city: "Bhopal",
        postalCode: "462011",
      },
    });
    expect(addressResponse.statusCode).toBe(200);
    const addressId = (addressResponse.json() as { id: string }).id;

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": `order-cancel-${Date.now()}`,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "COD",
        customerAddressId: addressId,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const orderId = (createResponse.json() as { order: { id: string } }).order.id;

    const cancelResponse = await app.inject({
      method: "POST",
      url: `/v1/orders/${orderId}/cancel`,
      headers: { authorization: `Bearer ${token}` },
      payload: { reason: "Changed my mind" },
    });
    expect(cancelResponse.statusCode).toBe(200);
    expect((cancelResponse.json() as { orderStatus: string }).orderStatus).toBe(
      "CANCELLED",
    );
  }, 60000);

  it("creates and verifies a Razorpay store payment without changing order status", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43213");
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Smart Bazaar");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const cartPut = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shop!.id,
        items: [{ productId: product!.id, quantity: 1 }],
      },
    });
    expect(cartPut.statusCode).toBe(200);

    const addressResponse = await app.inject({
      method: "POST",
      url: "/v1/me/addresses",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        label: "Home",
        addressLine: "12 MP Nagar",
        city: "Bhopal",
        postalCode: "462011",
      },
    });
    expect(addressResponse.statusCode).toBe(200);
    const addressId = (addressResponse.json() as { id: string }).id;

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": `order-rzp-${Date.now()}`,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "RAZORPAY",
        customerAddressId: addressId,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      order: {
        id: string;
        orderStatus: string;
        paymentStatus: string;
        paymentMode: string;
        actions: string[];
      };
      actions: string[];
    };
    expect(created.order.orderStatus).toBe("PENDING_VENDOR_ACCEPTANCE");
    expect(created.order.paymentStatus).toBe("PENDING");
    expect(created.order.paymentMode).toBe("RAZORPAY");
    expect(created.actions).toContain("pay_now");
    expect(created.order.actions).toContain("pay_now");

    const cartAfterCreate = await app.inject({
      method: "GET",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(cartAfterCreate.statusCode).toBe(200);
    expect(
      (cartAfterCreate.json() as { itemCount: number }).itemCount,
    ).toBeGreaterThan(0);

    const rzpOrder = await app.inject({
      method: "POST",
      url: "/v1/payments/razorpay/orders",
      headers: { authorization: `Bearer ${token}` },
      payload: { orderId: created.order.id },
    });
    if (rzpOrder.statusCode !== 200) {
      console.error("razorpay order", rzpOrder.statusCode, rzpOrder.json());
    }
    expect(rzpOrder.statusCode).toBe(200);
    const session = rzpOrder.json() as {
      razorpayOrderId: string;
      amountMinor: number;
    };
    expect(session.razorpayOrderId).toBeTruthy();

    const rzpRetry = await app.inject({
      method: "POST",
      url: "/v1/payments/razorpay/orders",
      headers: { authorization: `Bearer ${token}` },
      payload: { orderId: created.order.id },
    });
    expect(rzpRetry.statusCode).toBe(200);
    expect(
      (rzpRetry.json() as { razorpayOrderId: string }).razorpayOrderId,
    ).toBe(session.razorpayOrderId);

    const verify = await app.inject({
      method: "POST",
      url: "/v1/payments/razorpay/verify",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        orderId: created.order.id,
        razorpayOrderId: session.razorpayOrderId,
        razorpayPaymentId: "pay_test",
        razorpaySignature: process.env.RAZORPAY_KEY_SECRET
          ? createHmac("sha256", process.env.RAZORPAY_KEY_SECRET)
              .update(`${session.razorpayOrderId}|pay_test`)
              .digest("hex")
          : "sig_test",
      },
    });
    expect(verify.statusCode).toBe(200);
    const verified = verify.json() as {
      paymentStatus: string;
      verified: boolean;
    };
    expect(verified.verified).toBe(true);
    expect(verified.paymentStatus).toBe("CAPTURED");

    const verifyAgain = await app.inject({
      method: "POST",
      url: "/v1/payments/razorpay/verify",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        orderId: created.order.id,
        razorpayOrderId: session.razorpayOrderId,
        razorpayPaymentId: "pay_test",
        razorpaySignature: "",
      },
    });
    expect(verifyAgain.statusCode).toBe(200);
    expect(
      (verifyAgain.json() as { verified: boolean; paymentStatus: string })
        .verified,
    ).toBe(true);
    expect(
      (verifyAgain.json() as { paymentStatus: string }).paymentStatus,
    ).toBe("CAPTURED");

    const after = await app.inject({
      method: "GET",
      url: `/v1/orders/${created.order.id}`,
      headers: { authorization: `Bearer ${token}` },
    });
    const afterBody = after.json() as {
      orderStatus: string;
      paymentStatus: string;
    };
    expect(afterBody.orderStatus).toBe("PENDING_VENDOR_ACCEPTANCE");
    expect(afterBody.paymentStatus).toBe("CAPTURED");

    const cartAfterPay = await app.inject({
      method: "GET",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(
      (cartAfterPay.json() as { itemCount: number }).itemCount,
    ).toBe(0);
  }, 60000);

  it("overrides client RAZORPAY when the vendor paymentFlow is DIRECT_UPI", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43214");
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const cartPut = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shop!.id,
        items: [{ productId: product!.id, quantity: 1 }],
      },
    });
    expect(cartPut.statusCode).toBe(200);

    const addressResponse = await app.inject({
      method: "POST",
      url: "/v1/me/addresses",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        label: "Home",
        addressLine: "12 MP Nagar",
        city: "Bhopal",
        postalCode: "462011",
      },
    });
    expect(addressResponse.statusCode).toBe(200);
    const addressId = (addressResponse.json() as { id: string }).id;

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": `order-flow-override-${Date.now()}`,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "RAZORPAY",
        customerAddressId: addressId,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const created = createResponse.json() as {
      order: { id: string; paymentMode: string };
    };
    expect(created.order.paymentMode).toBe("DIRECT_UPI");

    const rzpOrder = await app.inject({
      method: "POST",
      url: "/v1/payments/razorpay/orders",
      headers: { authorization: `Bearer ${token}` },
      payload: { orderId: created.order.id },
    });
    expect(rzpOrder.statusCode).toBe(422);
  }, 60000);

  it("scopes create-order idempotency to the customer so Direct UPI GET does not 404", async () => {
    if (!hasDatabase) return;

    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const sharedKey = `order-${shop!.id}-deadbeef`;

    const placeDirectUpi = async (phoneSuffix: string) => {
      const token = await loginCustomer(phoneSuffix);
      const cartPut = await app.inject({
        method: "PUT",
        url: "/v1/cart",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          vendorId: shop!.id,
          items: [{ productId: product!.id, quantity: 1 }],
        },
      });
      expect(cartPut.statusCode).toBe(200);

      const addressResponse = await app.inject({
        method: "POST",
        url: "/v1/me/addresses",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          label: "Home",
          addressLine: "12 MP Nagar",
          city: "Bhopal",
          postalCode: "462011",
        },
      });
      expect(addressResponse.statusCode).toBe(200);
      const addressId = (addressResponse.json() as { id: string }).id;

      const createResponse = await app.inject({
        method: "POST",
        url: "/v1/orders",
        headers: {
          authorization: `Bearer ${token}`,
          "idempotency-key": sharedKey,
        },
        payload: {
          vendorId: shop!.id,
          fulfillmentType: "VENDOR_DELIVERY",
          paymentMode: "DIRECT_UPI",
          customerAddressId: addressId,
        },
      });
      expect(createResponse.statusCode).toBe(200);
      const created = createResponse.json() as { order: { id: string } };

      const getResponse = await app.inject({
        method: "GET",
        url: `/v1/orders/${created.order.id}`,
        headers: { authorization: `Bearer ${token}` },
      });
      expect(getResponse.statusCode).toBe(200);
      return { token, orderId: created.order.id };
    };

    const first = await placeDirectUpi("43230");
    const second = await placeDirectUpi("43231");
    expect(second.orderId).not.toBe(first.orderId);

    const retry = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${first.token}`,
        "idempotency-key": sharedKey,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "DIRECT_UPI",
      },
    });
    expect(retry.statusCode).toBe(200);
    expect((retry.json() as { order: { id: string } }).order.id).toBe(
      first.orderId,
    );
  }, 60000);

  it("creates a new order when idempotency key matches a previous terminal order", async () => {
    if (!hasDatabase) return;

    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const token = await loginCustomer("43233");
    const cartPut = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shop!.id,
        items: [{ productId: product!.id, quantity: 1 }],
      },
    });
    expect(cartPut.statusCode).toBe(200);

    const addressResponse = await app.inject({
      method: "POST",
      url: "/v1/me/addresses",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        label: "Home",
        addressLine: "12 MP Nagar",
        city: "Bhopal",
        postalCode: "462011",
      },
    });
    expect(addressResponse.statusCode).toBe(200);
    const addressId = (addressResponse.json() as { id: string }).id;

    const idempotencyKey = `order-${shop!.id}-reorder-after-expired`;

    const createFirst = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": idempotencyKey,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "DIRECT_UPI",
        customerAddressId: addressId,
      },
    });
    expect(createFirst.statusCode).toBe(200);
    const firstOrderId = (createFirst.json() as { order: { id: string } })
      .order.id;

    await app.repos!.order.updateOrderStatus({
      orderId: firstOrderId,
      fromStatus: "PENDING_VENDOR_ACCEPTANCE",
      toStatus: "EXPIRED",
      reason: "Vendor did not respond within 5 minutes",
    });

    const createSecond = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": idempotencyKey,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "DIRECT_UPI",
        customerAddressId: addressId,
      },
    });
    expect(createSecond.statusCode).toBe(200);
    const secondOrderId = (createSecond.json() as { order: { id: string } })
      .order.id;
    expect(secondOrderId).not.toBe(firstOrderId);
    expect(
      (createSecond.json() as { order: { orderStatus: string } }).order
        .orderStatus,
    ).toBe("PENDING_VENDOR_ACCEPTANCE");
  }, 60000);

  it("writes order_status_history when pending orders expire", async () => {
    if (!hasDatabase || !app.repos) return;

    const token = await loginCustomer("43219");
    const me = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(me.statusCode).toBe(200);
    const userId = (me.json() as { id: string }).id;

    const vendors = await app.repos.vendor.discoverCandidates({
      minLat: -90,
      maxLat: 90,
      minLng: -180,
      maxLng: 180,
    });
    let vendorId: string | undefined;
    let product: { id: string; name: string } | undefined;
    for (const candidate of vendors) {
      const products = await app.repos.catalog.listAvailableProductsByVendor(
        candidate.id,
      );
      if (products[0]?.product) {
        vendorId = candidate.id;
        product = products[0].product;
        break;
      }
    }
    expect(vendorId).toBeTruthy();
    expect(product).toBeTruthy();

    const order = await app.repos.order.createOrder({
      orderNumber: `EXP-${Date.now()}`,
      userId,
      vendorId: vendorId!,
      paymentMode: "COD",
      fulfillmentType: "SELF_PICKUP",
      subtotal: "10.00",
      taxAmount: "0.00",
      deliveryFee: "0.00",
      platformFee: "0.00",
      discountAmount: "0.00",
      totalAmount: "10.00",
      expiresAt: new Date(Date.now() - 60_000),
      orderStatus: "PENDING_VENDOR_ACCEPTANCE",
      paymentStatus: "PENDING",
      items: [
        {
          productId: product!.id,
          productNameSnapshot: product!.name,
          quantity: 1,
          unitPrice: "10.00",
          mrp: "10.00",
          discountAmount: "0.00",
          taxAmount: "0.00",
          lineTotal: "10.00",
          requiresPreparation: true,
        },
      ],
    });

    const expired = await app.repos.order.expirePendingOrders();
    expect(expired.some((row) => row.id === order.id)).toBe(true);

    const history = await app.repos.order.listStatusHistory(order.id);
    expect(
      history.some(
        (row) =>
          row.fromStatus === "PENDING_VENDOR_ACCEPTANCE" &&
          row.toStatus === "EXPIRED",
      ),
    ).toBe(true);

    const vendor = await app.repos.vendor.findById(vendorId!);
    const ownerUserId = vendor?.ownerUserId;
    const overdue = await app.repos.order.createOrder({
      orderNumber: `EXP-DASH-${Date.now()}`,
      userId,
      vendorId: vendorId!,
      paymentMode: "COD",
      fulfillmentType: "SELF_PICKUP",
      subtotal: "10.00",
      taxAmount: "0.00",
      deliveryFee: "0.00",
      platformFee: "0.00",
      discountAmount: "0.00",
      totalAmount: "10.00",
      expiresAt: new Date(Date.now() - 60_000),
      orderStatus: "PENDING_VENDOR_ACCEPTANCE",
      paymentStatus: "PENDING",
      items: [
        {
          productId: product!.id,
          productNameSnapshot: product!.name,
          quantity: 1,
          unitPrice: "10.00",
          mrp: "10.00",
          discountAmount: "0.00",
          taxAmount: "0.00",
          lineTotal: "10.00",
          requiresPreparation: true,
        },
      ],
    });

    if (ownerUserId) {
      const dashboard = await app.services!.vendor.getDashboard(ownerUserId);
      expect(Array.isArray(dashboard.recentOrders)).toBe(true);
    }

    const maybeExpired = await app.repos.order.findById(overdue.id);
    if (maybeExpired?.orderStatus === "PENDING_VENDOR_ACCEPTANCE") {
      const expiredByJob = await app.repos.order.expirePendingOrders();
      expect(expiredByJob.some((row) => row.id === overdue.id)).toBe(true);
    }
    const expiredRow = await app.repos.order.findById(overdue.id);
    expect(expiredRow?.orderStatus).toBe("EXPIRED");
    const dashboardHistory = await app.repos.order.listStatusHistory(overdue.id);
    expect(
      dashboardHistory.some(
        (row) =>
          row.fromStatus === "PENDING_VENDOR_ACCEPTANCE" &&
          row.toStatus === "EXPIRED",
      ),
    ).toBe(true);
  }, 60000);

  it("cancels confirmed orders when payment is not made before the deadline", async () => {
    if (!hasDatabase || !app.repos) return;

    const token = await loginCustomer("43220");
    const me = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(me.statusCode).toBe(200);
    const userId = (me.json() as { id: string }).id;

    const vendors = await app.repos.vendor.discoverCandidates({
      minLat: -90,
      maxLat: 90,
      minLng: -180,
      maxLng: 180,
    });
    let vendorId: string | undefined;
    let product: { id: string; name: string } | undefined;
    for (const candidate of vendors) {
      const products = await app.repos.catalog.listAvailableProductsByVendor(
        candidate.id,
      );
      if (products[0]?.product) {
        vendorId = candidate.id;
        product = products[0].product;
        break;
      }
    }
    expect(vendorId).toBeTruthy();
    expect(product).toBeTruthy();

    const order = await app.repos.order.createOrder({
      orderNumber: `PAY-EXP-${Date.now()}`,
      userId: userId!,
      vendorId: vendorId!,
      paymentMode: "DIRECT_UPI",
      fulfillmentType: "SELF_PICKUP",
      subtotal: "10.00",
      taxAmount: "0.00",
      deliveryFee: "0.00",
      platformFee: "0.00",
      discountAmount: "0.00",
      totalAmount: "10.00",
      expiresAt: new Date(Date.now() - 60_000),
      orderStatus: "CONFIRMED",
      paymentStatus: "PENDING",
      items: [
        {
          productId: product!.id,
          productNameSnapshot: product!.name,
          quantity: 1,
          unitPrice: "10.00",
          mrp: "10.00",
          discountAmount: "0.00",
          taxAmount: "0.00",
          lineTotal: "10.00",
          requiresPreparation: true,
        },
      ],
    });

    const cancelled = await app.repos.order.cancelUnpaidPaymentExpired();
    expect(cancelled.some((row) => row.id === order.id)).toBe(true);

    const history = await app.repos.order.listStatusHistory(order.id);
    expect(
      history.some(
        (row) =>
          row.fromStatus === "CONFIRMED" && row.toStatus === "CANCELLED",
      ),
    ).toBe(true);
  }, 60000);

  it("deletes a saved address after it was used on an order", async () => {
    if (!hasDatabase || !app.repos) return;

    const token = await loginCustomer("43901");
    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const cartPut = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shop!.id,
        items: [{ productId: product!.id, quantity: 1 }],
      },
    });
    expect(cartPut.statusCode).toBe(200);

    const addressResponse = await app.inject({
      method: "POST",
      url: "/v1/me/addresses",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        label: "Home",
        addressLine: "12 MP Nagar",
        city: "Bhopal",
        postalCode: "462011",
      },
    });
    expect(addressResponse.statusCode).toBe(200);
    const addressId = (addressResponse.json() as { id: string }).id;

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": `addr-del-${Date.now()}`,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "VENDOR_DELIVERY",
        paymentMode: "COD",
        customerAddressId: addressId,
      },
    });
    expect(createResponse.statusCode).toBe(200);
    const orderId = (createResponse.json() as { order: { id: string } }).order
      .id;

    const deleteResponse = await app.inject({
      method: "DELETE",
      url: `/v1/me/addresses/${addressId}`,
      headers: { authorization: `Bearer ${token}` },
    });
    expect(deleteResponse.statusCode).toBe(200);
    expect((deleteResponse.json() as { success: boolean }).success).toBe(true);

    const listed = await app.inject({
      method: "GET",
      url: "/v1/me/addresses",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(listed.statusCode).toBe(200);
    const remaining = (
      listed.json() as { data: Array<{ id: string }> }
    ).data.filter((address) => address.id === addressId);
    expect(remaining).toEqual([]);

    const order = await app.repos.order.findById(orderId);
    expect(order?.customerAddressId).toBeNull();
    expect(order?.deliveryAddressSnapshot).toContain("12 MP Nagar");
  }, 60000);

  it("stores ordersCount on the customer profile after placing an order", async () => {
    if (!hasDatabase) return;

    const token = await loginCustomer("43117");
    const meBefore = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(meBefore.statusCode).toBe(200);
    const beforeCount =
      (meBefore.json() as { ordersCount?: number }).ordersCount ?? 0;

    const discovery = await app.inject({
      method: "GET",
      url: `/v1/discovery?lat=${discoveryLat}&lng=${discoveryLng}&radiusMeters=5000`,
    });
    const shop = (
      discovery.json() as {
        vendors: Array<{ id: string; name: string }>;
      }
    ).vendors.find((vendor) => vendor.name === "Punjabi Dhaba");
    expect(shop).toBeTruthy();

    const catalogue = await app.inject({
      method: "GET",
      url: `/v1/vendors/${shop!.id}/catalogue`,
    });
    const product = (
      catalogue.json() as {
        products: Array<{ id: string }>;
      }
    ).products[0];
    expect(product).toBeTruthy();

    const cartPut = await app.inject({
      method: "PUT",
      url: "/v1/cart",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        vendorId: shop!.id,
        items: [{ productId: product!.id, quantity: 1 }],
      },
    });
    expect(cartPut.statusCode).toBe(200);

    const createResponse = await app.inject({
      method: "POST",
      url: "/v1/orders",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": `orders-count-${Date.now()}`,
      },
      payload: {
        vendorId: shop!.id,
        fulfillmentType: "SELF_PICKUP",
        paymentMode: "COD",
      },
    });
    expect(createResponse.statusCode).toBe(200);

    const meAfter = await app.inject({
      method: "GET",
      url: "/v1/me",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(meAfter.statusCode).toBe(200);
    expect((meAfter.json() as { ordersCount: number }).ordersCount).toBe(
      beforeCount + 1,
    );
  }, 60000);
});
