import { createHmac } from "node:crypto";

import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { badRequest } from "../utils/errors.js";

type WhatsAppInteractivePayload = {
  messaging_product: "whatsapp";
  to: string;
  type: "interactive";
  interactive: {
    type: "button";
    body: { text: string };
    action: {
      buttons: Array<{
        type: "reply";
        reply: { id: string; title: string };
      }>;
    };
  };
};

export class WhatsAppService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  isConfigured() {
    return Boolean(
      this.config.whatsapp.accessToken && this.config.whatsapp.phoneNumberId,
    );
  }

  private graphUrl(path: string) {
    const base =
      this.config.whatsapp.apiUrl?.trim() ||
      "https://graph.facebook.com/v21.0";
    return `${base.replace(/\/$/, "")}/${path}`;
  }

  private normalizePhone(phone: string) {
    const digits = phone.replace(/\D/g, "");
    if (digits.length === 10) {
      return `91${digits}`;
    }
    return digits;
  }

  async sendOrderRequestToVendor(input: {
    orderId: string;
    orderNumber: string;
    vendorId: string;
    vendorWhatsapp: string;
    totalMinor: number;
    itemSummary: string;
    fulfillmentLabel: string;
  }) {
    const to = this.normalizePhone(input.vendorWhatsapp);
    const amount = (input.totalMinor / 100).toFixed(2);
    const body =
      `New Nazdikwala order ${input.orderNumber}\n` +
      `${input.fulfillmentLabel}\n` +
      `${input.itemSummary}\n` +
      `Total: ₹${amount}\n` +
      `Respond within 5 minutes.`;

    const payload: WhatsAppInteractivePayload = {
      messaging_product: "whatsapp",
      to,
      type: "interactive",
      interactive: {
        type: "button",
        body: { text: body },
        action: {
          buttons: [
            {
              type: "reply",
              reply: {
                id: `accept:${input.orderId}`,
                title: "ACCEPT",
              },
            },
            {
              type: "reply",
              reply: {
                id: `reject:${input.orderId}`,
                title: "REJECT",
              },
            },
          ],
        },
      },
    };

    return this.sendMessage(payload, {
      orderId: input.orderId,
      vendorId: input.vendorId,
      eventType: "order_request_sent",
    });
  }

  async sendTextMessage(input: {
    to: string;
    text: string;
    orderId?: string;
    vendorId?: string;
    eventType?: string;
  }) {
    const payload = {
      messaging_product: "whatsapp" as const,
      to: this.normalizePhone(input.to),
      type: "text" as const,
      text: { body: input.text },
    };
    return this.sendMessage(payload, {
      orderId: input.orderId,
      vendorId: input.vendorId,
      eventType: input.eventType ?? "text_message",
    });
  }

  private async sendMessage(
    payload: Record<string, unknown>,
    meta: {
      orderId?: string;
      vendorId?: string;
      eventType: string;
    },
  ) {
    const event = await this.repos.whatsappEvent.create({
      eventType: meta.eventType,
      orderId: meta.orderId,
      vendorId: meta.vendorId,
      payload,
    });

    if (!this.isConfigured()) {
      return {
        sent: false,
        reason: "WhatsApp credentials not configured",
        eventId: event.id,
      };
    }

    try {
      const response = await fetch(
        this.graphUrl(`${this.config.whatsapp.phoneNumberId}/messages`),
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${this.config.whatsapp.accessToken}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify(payload),
        },
      );

      const body = (await response.json()) as {
        messages?: Array<{ id: string }>;
        error?: { message: string };
      };

      if (!response.ok) {
        return {
          sent: false,
          reason: body.error?.message ?? `HTTP ${response.status}`,
          eventId: event.id,
        };
      }

      const externalId = body.messages?.[0]?.id;
      if (externalId) {
        await this.repos.whatsappEvent.create({
          externalId,
          eventType: `${meta.eventType}_delivered`,
          orderId: meta.orderId,
          vendorId: meta.vendorId,
          payload: body as Record<string, unknown>,
        });
      }

      await this.repos.whatsappEvent.markProcessed(event.id);
      return { sent: true, externalId, eventId: event.id };
    } catch (error) {
      return {
        sent: false,
        reason: error instanceof Error ? error.message : "send failed",
        eventId: event.id,
      };
    }
  }

  verifyWebhookSignature(rawBody: string, signatureHeader?: string) {
    const secret = this.config.whatsapp.webhookSecret;
    if (!secret) {
      if (this.config.apiEnv === "production") {
        throw badRequest("WhatsApp webhook secret is not configured");
      }
      return true;
    }
    if (!signatureHeader?.startsWith("sha256=")) {
      return false;
    }
    const expected = createHmac("sha256", secret)
      .update(rawBody)
      .digest("hex");
    return signatureHeader.slice("sha256=".length) === expected;
  }

  parseInteractiveReply(payload: Record<string, unknown>) {
    const entry = (payload.entry as Array<Record<string, unknown>>)?.[0];
    const change = (entry?.changes as Array<Record<string, unknown>>)?.[0];
    const value = change?.value as Record<string, unknown> | undefined;
    const messages = value?.messages as Array<Record<string, unknown>> | undefined;
    const message = messages?.[0];
    if (!message || message.type !== "interactive") {
      return null;
    }

    const interactive = message.interactive as Record<string, unknown>;
    const buttonReply = interactive.button_reply as
      | { id: string; title: string }
      | undefined;
    if (!buttonReply?.id) {
      return null;
    }

    const [action, orderId] = buttonReply.id.split(":");
    if (!orderId || !["accept", "reject"].includes(action)) {
      return null;
    }

    const externalId = String(message.id ?? "");
    return {
      action: action as "accept" | "reject",
      orderId,
      externalId,
      raw: payload,
    };
  }
}
