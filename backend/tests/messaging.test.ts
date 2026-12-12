import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("messaging", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  const shopLat = 23.2599;
  const shopLng = 77.4126;
  const uniqueSuffix = Date.now().toString().slice(-4);
  const vendorPhone = `98765${uniqueSuffix}1`;
  const customerPhone = `87654${uniqueSuffix}1`;

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    await app.close();
  });

  async function loginCustomer(phone: string) {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({
          message: "OTP verified",
          type: "success",
        }),
        { status: 200 },
      )) as unknown as typeof fetch;

    const loginResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/login",
      payload: {
        access_token: `integration-token-${phone}`,
        phone,
      },
    });
    expect(loginResponse.statusCode).toBe(200);
    return (loginResponse.json() as { accessToken: string }).accessToken;
  }

  async function loginVendor(phone: string) {
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    return (verifyResponse.json() as { accessToken: string }).accessToken;
  }

  it(
    "customer and vendor can exchange messages in a conversation",
    async () => {
      if (!hasDatabase) return;

      const vendorToken = await loginVendor(vendorPhone);
      const shopName = `Messaging Shop ${uniqueSuffix}`;

      const createVendorResponse = await app.inject({
        method: "POST",
        url: "/v1/vendors",
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: {
          name: shopName,
          latitude: shopLat,
          longitude: shopLng,
          locality: "Messaging Colony",
          vendorKind: "SHOP",
          supportsDelivery: true,
          deliveryFee: 20,
          upiId: "shop@upi",
        },
      });
      expect(createVendorResponse.statusCode).toBe(200);
      const vendorId = (createVendorResponse.json() as { id: string }).id;

      const customerToken = await loginCustomer(customerPhone);

      const createConversationResponse = await app.inject({
        method: "POST",
        url: "/v1/conversations",
        headers: { authorization: `Bearer ${customerToken}` },
        payload: { vendorId },
      });
      expect(createConversationResponse.statusCode).toBe(200);
      const conversation = createConversationResponse.json() as {
        id: string;
        vendorId: string;
        vendorName: string;
      };
      expect(conversation.vendorId).toBe(vendorId);
      expect(conversation.vendorName).toBe(shopName);

      const sendCustomerMessageResponse = await app.inject({
        method: "POST",
        url: `/v1/conversations/${conversation.id}/messages`,
        headers: { authorization: `Bearer ${customerToken}` },
        payload: { body: "Hello, is this item available?" },
      });
      expect(sendCustomerMessageResponse.statusCode).toBe(200);
      const customerMessage = sendCustomerMessageResponse.json() as {
        id: string;
        senderRole: string;
        body: string;
      };
      expect(customerMessage.senderRole).toBe("CUSTOMER");
      expect(customerMessage.body).toBe("Hello, is this item available?");

      const vendorListResponse = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/conversations",
        headers: { authorization: `Bearer ${vendorToken}` },
      });
      expect(vendorListResponse.statusCode).toBe(200);
      const vendorConversations = (
        vendorListResponse.json() as {
          data: Array<{
            id: string;
            unreadCount: number;
            lastMessagePreview: string;
          }>;
        }
      ).data;
      const vendorThread = vendorConversations.find(
        (entry) => entry.id === conversation.id,
      );
      expect(vendorThread).toBeDefined();
      expect(vendorThread!.unreadCount).toBe(1);
      expect(vendorThread!.lastMessagePreview).toBe(
        "Hello, is this item available?",
      );

      const vendorNotificationsResponse = await app.inject({
        method: "GET",
        url: "/v1/notifications?limit=10",
        headers: { authorization: `Bearer ${vendorToken}` },
      });
      expect(vendorNotificationsResponse.statusCode).toBe(200);
      const vendorNotifications = (
        vendorNotificationsResponse.json() as {
          data: Array<{
            body: string;
            data?: { type?: string; conversationId?: string };
          }>;
        }
      ).data;
      const messageAlert = vendorNotifications.find(
        (entry) => entry.data?.type === "vendor_message",
      );
      expect(messageAlert).toBeDefined();
      expect(messageAlert!.body).toBe("Hello, is this item available?");
      expect(messageAlert!.data?.conversationId).toBe(conversation.id);

      const vendorMessagesResponse = await app.inject({
        method: "GET",
        url: `/v1/vendors/me/conversations/${conversation.id}/messages`,
        headers: { authorization: `Bearer ${vendorToken}` },
      });
      expect(vendorMessagesResponse.statusCode).toBe(200);
      const vendorMessages = (
        vendorMessagesResponse.json() as {
          data: Array<{ body: string; senderRole: string }>;
        }
      ).data;
      expect(vendorMessages).toHaveLength(1);
      expect(vendorMessages[0]!.body).toBe("Hello, is this item available?");

      const sendVendorMessageResponse = await app.inject({
        method: "POST",
        url: `/v1/vendors/me/conversations/${conversation.id}/messages`,
        headers: { authorization: `Bearer ${vendorToken}` },
        payload: { body: "Yes, it is available today." },
      });
      expect(sendVendorMessageResponse.statusCode).toBe(200);
      const vendorMessage = sendVendorMessageResponse.json() as {
        senderRole: string;
        body: string;
      };
      expect(vendorMessage.senderRole).toBe("VENDOR");
      expect(vendorMessage.body).toBe("Yes, it is available today.");

      const customerListResponse = await app.inject({
        method: "GET",
        url: "/v1/conversations",
        headers: { authorization: `Bearer ${customerToken}` },
      });
      expect(customerListResponse.statusCode).toBe(200);
      const customerConversations = (
        customerListResponse.json() as {
          data: Array<{ id: string; unreadCount: number }>;
        }
      ).data;
      const customerThread = customerConversations.find(
        (entry) => entry.id === conversation.id,
      );
      expect(customerThread).toBeDefined();
      expect(customerThread!.unreadCount).toBe(1);

      const markReadResponse = await app.inject({
        method: "POST",
        url: `/v1/conversations/${conversation.id}/read`,
        headers: { authorization: `Bearer ${customerToken}` },
      });
      expect(markReadResponse.statusCode).toBe(200);

      const customerMessagesResponse = await app.inject({
        method: "GET",
        url: `/v1/conversations/${conversation.id}/messages`,
        headers: { authorization: `Bearer ${customerToken}` },
      });
      expect(customerMessagesResponse.statusCode).toBe(200);
      const customerMessages = (
        customerMessagesResponse.json() as {
          data: Array<{ body: string; senderRole: string; isRead: boolean }>;
        }
      ).data;
      expect(customerMessages).toHaveLength(2);
      expect(customerMessages[1]!.isRead).toBe(true);
    },
    60000,
  );
});
