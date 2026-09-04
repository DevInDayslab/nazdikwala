import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { badRequest, conflict, notFound, unprocessable } from "../utils/errors.js";
import { fromMinorUnits, toMinorUnits } from "../utils/money.js";
import {
  createRazorpayProviderOrder,
  createRazorpayRefund,
  isRazorpayConfigured,
  verifyRazorpayPaymentSignature,
} from "../utils/razorpay.js";
import {
  buildTicketQrPayload,
  newTicketCode,
  parseTicketQrPayload,
} from "../utils/ticket-qr.js";

type TicketRow = {
  id: string;
  userId: string;
  eventId: string;
  purchaseId: string;
  quantity: number;
  ticketCode: string;
  status: string;
  amount: string;
  providerOrderId: string | null;
  providerPaymentId: string | null;
  createdAt: Date;
};

export class EventTicketService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async listMine(userId: string) {
    const rows = await this.repos.localEvent.listTicketsForUser(userId);
    return rows.map(({ ticket, event }) => this.serialize(ticket, event));
  }

  async getMine(userId: string, ticketId: string) {
    const ticket = await this.repos.localEvent.findTicketById(ticketId);
    if (!ticket || ticket.userId !== userId) {
      throw notFound("Ticket not found");
    }
    const event = await this.repos.localEvent.findById(ticket.eventId);
    return this.serialize(ticket, event);
  }

  async purchase(userId: string, eventId: string, quantity = 1) {
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > 10) {
      throw badRequest("quantity must be between 1 and 10");
    }

    const event = await this.repos.localEvent.findById(eventId);
    if (!event || event.status === "DRAFT") {
      throw notFound("Event not found");
    }

    const unitMinor = event.ticketPriceMinor ?? 10000;
    const amountMinor = unitMinor * quantity;
    const purchaseId = crypto.randomUUID();
    const codes = Array.from({ length: quantity }, () => newTicketCode());

    let providerOrderId: string | null = null;
    let captured = amountMinor === 0;
    let providerPaymentId: string | null = null;

    if (amountMinor > 0) {
      if (isRazorpayConfigured(this.config.razorpay)) {
        providerOrderId = await createRazorpayProviderOrder(this.config.razorpay, {
          amountMinor,
          receipt: `tix_${purchaseId.replace(/-/g, "").slice(0, 8)}`,
          notes: {
            purpose: "EVENT_TICKET",
            eventId,
            userId,
            purchaseId,
          },
        });
      } else if (this.config.apiEnv !== "production") {
        providerOrderId = `order_tix_${crypto.randomUUID().replace(/-/g, "").slice(0, 14)}`;
        providerPaymentId = `pay_dev_${purchaseId.replace(/-/g, "").slice(0, 8)}`;
        captured = true;
      } else {
        throw unprocessable("Razorpay is not configured");
      }
    }

    const tickets = await this.repos.localEvent.createTickets(
      codes.map((ticketCode) => ({
        userId,
        eventId,
        purchaseId,
        quantity: 1,
        ticketCode,
        status: captured ? "CONFIRMED" : "PENDING",
        amount: fromMinorUnits(unitMinor),
        providerOrderId,
        providerPaymentId,
      })),
    );

    const serialized = tickets.map((ticket) => this.serialize(ticket, event));
    return {
      tickets: serialized,
      ticket: serialized[0],
      quantity,
      purchaseId,
      razorpayOrderId: providerOrderId,
      amountMinor,
      currency: "INR",
      keyId: this.config.razorpay.keyId || "rzp_test_placeholder",
      captured,
    };
  }

  async verify(
    userId: string,
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
  ) {
    if (
      this.config.apiEnv === "production" ||
      isRazorpayConfigured(this.config.razorpay)
    ) {
      const valid = verifyRazorpayPaymentSignature(this.config.razorpay, input);
      if (!valid) {
        throw badRequest("Invalid Razorpay payment signature");
      }
    }

    const existing = await this.repos.localEvent.findTicketsByProviderOrderId(
      input.razorpayOrderId,
    );
    if (existing.length === 0 || existing.some((row) => row.userId !== userId)) {
      throw notFound("Ticket not found");
    }

    const confirmed = existing.every((row) => row.status === "CONFIRMED")
      ? existing
      : await this.repos.localEvent.confirmTicketsByProviderOrderId(
          input.razorpayOrderId,
          input.razorpayPaymentId,
        );

    const event = await this.repos.localEvent.findById(confirmed[0]!.eventId);
    const tickets = confirmed.map((ticket) => this.serialize(ticket, event));
    return { tickets, ticket: tickets[0] };
  }

  async scan(payload: string) {
    const parsed = parseTicketQrPayload(this.config.jwtSecret, payload);
    if (!parsed) {
      throw badRequest("Invalid ticket QR");
    }
    const ticket = await this.repos.localEvent.findTicketById(parsed.ticketId);
    if (!ticket || ticket.ticketCode !== parsed.ticketCode) {
      throw notFound("Ticket not found");
    }
    if (ticket.status === "USED") {
      throw conflict("Ticket already used");
    }
    if (ticket.status !== "CONFIRMED") {
      throw unprocessable(`Ticket cannot be scanned in status ${ticket.status}`);
    }
    const used = await this.repos.localEvent.setTicketStatus(ticket.id, "USED");
    const event = await this.repos.localEvent.findById(ticket.eventId);
    return this.serialize(used ?? ticket, event);
  }

  async cancel(userId: string, ticketId: string) {
    const ticket = await this.repos.localEvent.findTicketById(ticketId);
    if (!ticket || ticket.userId !== userId) {
      throw notFound("Ticket not found");
    }
    if (ticket.status === "CANCELLED" || ticket.status === "REFUNDED") {
      const event = await this.repos.localEvent.findById(ticket.eventId);
      return this.serialize(ticket, event);
    }
    if (ticket.status === "USED") {
      throw unprocessable("Used tickets cannot be cancelled");
    }

    if (ticket.status === "PENDING") {
      const cancelled = await this.repos.localEvent.setTicketStatus(
        ticket.id,
        "CANCELLED",
      );
      const event = await this.repos.localEvent.findById(ticket.eventId);
      return this.serialize(cancelled ?? ticket, event);
    }

    if (ticket.status !== "CONFIRMED") {
      throw unprocessable(`Ticket cannot be cancelled in status ${ticket.status}`);
    }

    await this.refundCapturedTicket(ticket);
    const refunded = await this.repos.localEvent.setTicketStatus(
      ticket.id,
      "REFUNDED",
    );
    const event = await this.repos.localEvent.findById(ticket.eventId);
    return this.serialize(refunded ?? ticket, event);
  }

  private async refundCapturedTicket(ticket: TicketRow) {
    const amountMinor = toMinorUnits(ticket.amount);
    if (amountMinor <= 0) {
      return;
    }
    if (!ticket.providerPaymentId) {
      throw unprocessable("No captured Razorpay payment found for refund");
    }
    if (isRazorpayConfigured(this.config.razorpay)) {
      await createRazorpayRefund(this.config.razorpay, {
        paymentId: ticket.providerPaymentId,
        amountMinor,
        notes: { ticketId: ticket.id, purchaseId: ticket.purchaseId },
      });
    } else if (this.config.apiEnv === "production") {
      throw unprocessable("Razorpay is not configured for refunds");
    }
  }

  private serialize(
    ticket: TicketRow,
    event: { title: string; startsAt: Date; venueName: string | null } | null,
  ) {
    return {
      id: ticket.id,
      eventId: ticket.eventId,
      purchaseId: ticket.purchaseId,
      eventTitle: event?.title ?? null,
      venueName: event?.venueName ?? null,
      startsAt: event?.startsAt.toISOString() ?? null,
      quantity: ticket.quantity,
      ticketCode: ticket.ticketCode,
      qrPayload: buildTicketQrPayload(
        this.config.jwtSecret,
        ticket.id,
        ticket.ticketCode,
      ),
      status: ticket.status,
      amountMinor: toMinorUnits(ticket.amount),
      providerOrderId: ticket.providerOrderId,
      createdAt: ticket.createdAt.toISOString(),
    };
  }
}
