import { describe, expect, test } from "bun:test";

import { IntegrationMessagingPartnerService } from "../src/services/integration-messaging-partner.service.js";

const ORIGIN = "https://api.nazdikwala.example";
const PHOTO_PATH = "/v1/media/00000000-0000-4000-8000-000000000001/content";

function serviceReturning(customerImageUrl: string | null) {
  const conversation = { id: "chat-1", customerImageUrl };
  const repos = {
    integration: {
      findByIntegrationId: async () => ({
        integrationId: "integration-1",
        vendorId: "vendor-1",
        status: "CONNECTED",
      }),
    },
    vendor: {
      findById: async () => ({ id: "vendor-1", ownerUserId: "owner-1" }),
    },
  };
  const messaging = {
    listForVendor: async () => [conversation],
    getConversationForVendor: async () => conversation,
    listMessagesAsVendor: async () => [],
  };
  return new IntegrationMessagingPartnerService(repos as never, {
    messaging: messaging as never,
    media: {} as never,
  });
}

/** The customer photo in the chat list and in an open chat. */
async function photos(customerImageUrl: string | null, origin?: string) {
  const service = serviceReturning(customerImageUrl);
  const list = await service.listConversations("integration-1", origin);
  const thread = await service.getThread("integration-1", "chat-1", origin);
  return [
    list.conversations[0]!.customerImageUrl,
    thread.conversation.customerImageUrl,
  ];
}

describe("Billing Baba chat customer photos", () => {
  test("sends an uploaded photo as a full URL", async () => {
    expect(await photos(PHOTO_PATH, ORIGIN)).toEqual([
      `${ORIGIN}${PHOTO_PATH}`,
      `${ORIGIN}${PHOTO_PATH}`,
    ]);
  });

  test("keeps a photo that is already a full URL", async () => {
    const external = "https://photos.example/customer.jpg";

    expect(await photos(external, ORIGIN)).toEqual([external, external]);
  });

  test("sends no photo when the customer has none", async () => {
    expect(await photos(null, ORIGIN)).toEqual([null, null]);
  });
});
