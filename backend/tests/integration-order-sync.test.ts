import { describe, expect, test } from "bun:test";

import type { Repositories } from "../src/repositories/index.js";
import { vendorOpsHub } from "../src/realtime/vendor-ops-hub.js";
import { IntegrationOrderBridgeService } from "../src/services/integration-order-bridge.service.js";
import type { IntegrationOutboxService } from "../src/services/integration-outbox.service.js";
import {
  isWithinStockBackfillWindow,
  mapNwOrderStatusToBb,
} from "../src/utils/integration-order-status.js";

type Row = Record<string, unknown>;

/** Bridge over in-memory repositories: only what an order sync touches. */
function harness() {
  const order: Row = {
    id: "order-1",
    orderNumber: "NW-1",
    userId: "user-1",
    vendorId: "vendor-1",
    orderStatus: "CONFIRMED",
    paymentStatus: "PENDING",
    paymentMode: "DIRECT_UPI",
    fulfillmentType: "VENDOR_DELIVERY",
    subtotal: "23.00",
    deliveryFee: "0",
    platformFee: "0",
    taxAmount: "0",
    discountAmount: "0",
    totalAmount: "23.00",
    createdAt: new Date("2026-01-01T10:00:00Z"),
    updatedAt: new Date("2026-01-01T10:00:00Z"),
    expiresAt: null,
    deliveredAt: null,
    completedAt: null,
    riderName: null,
    riderPhone: null,
    deliveryAddressSnapshot: "12 Main Street",
    customerNotes: null,
  };
  const sent: Row[] = [];
  const movements: Row[] = [];
  let mapping: Row | null = null;

  const repos = {
    order: {
      findById: async () => order,
      listItems: async () => [
        {
          id: "line-1",
          productId: "product-1",
          productNameSnapshot: "Soap",
          quantity: 1,
          unitPrice: "23.00",
          requiresPreparation: false,
        },
      ],
      listPayments: async () => [],
    },
    user: { getById: async () => ({ name: "Gloxal", phone: "9000000000" }) },
    vendor: {
      findById: async () => ({ id: "vendor-1", categoryId: null }),
      findCategoryById: async () => null,
    },
    delivery: { findCurrentDeliveryForOrder: async () => null },
    payment: { listRefundsForOrder: async () => [] },
    integration: {
      findByVendorAndProvider: async () => ({
        id: "vi-1",
        integrationId: "integration-1",
        status: "CONNECTED",
        billingBabaBusinessId: "business-1",
      }),
    },
    integrationOps: {
      findInvoiceMapping: async () => null,
      findActiveProductMappingByProductId: async () => ({
        mappingStatus: "ACTIVE",
        billingBabaItemId: "item-1",
      }),
      findOrderMapping: async () => mapping,
      upsertOrderMapping: async (input: Row) => {
        mapping = input;
        return input;
      },
      enqueueOutbound: async (input: Row) => {
        sent.push(input);
        return { row: input, created: true };
      },
      listReservationsForOrder: async () => [],
    },
  } as unknown as Repositories;

  const outbox = {
    processPending: async () => undefined,
    buildMovementIntentEnvelope: (input: Row) => input,
    enqueueMovementIntent: async (input: Row) => {
      movements.push(input);
    },
  } as unknown as IntegrationOutboxService;

  const bridge = new IntegrationOrderBridgeService(repos, outbox);
  const change = (patch: Row) =>
    Object.assign(order, patch, {
      updatedAt: new Date((order.updatedAt as Date).getTime() + 1000),
    });
  const payloads = () =>
    sent.map(
      (row) =>
        (row.payload as { data: { order_payload: Row; bb_online_order_status: string } })
          .data,
    );

  return { bridge, change, sent, movements, payloads };
}

describe("Billing Baba order sync", () => {
  test("sends one update per real change, including payment-only changes", async () => {
    const { bridge, change, sent, payloads } = harness();

    await bridge.onOrderChanged("order-1");
    await bridge.onOrderChanged("order-1");
    expect(sent).toHaveLength(1);

    change({ paymentStatus: "CUSTOMER_MARKED_PAID" });
    await bridge.onOrderChanged("order-1");
    change({ orderStatus: "CANCELLED" });
    await bridge.onOrderChanged("order-1");

    expect(sent).toHaveLength(3);
    expect(new Set(sent.map((row) => row.idempotencyKey)).size).toBe(3);
    expect(payloads()[2]!.bb_online_order_status).toBe("rejected");
    expect(payloads()[2]!.order_payload.order_status).toBe("CANCELLED");
    expect(payloads()[2]!.order_payload.allowed_actions).toEqual([]);
  });

  test("concurrent triggers for one change send it once", async () => {
    const { bridge, sent } = harness();
    await Promise.all([
      bridge.onOrderChanged("order-1"),
      bridge.onOrderChanged("order-1"),
    ]);
    expect(sent).toHaveLength(1);
  });

  test("includes the customer and the actions Billing Baba should offer", async () => {
    const { bridge, payloads } = harness();
    await bridge.onOrderChanged("order-1");
    const payload = payloads()[0]!.order_payload;
    expect(payload.customer_snapshot).toEqual({
      name: "Gloxal",
      phone: "9000000000",
      address: "12 Main Street",
    });
    expect(payload.fulfillment_blocked_reason).toBe(
      "Waiting for the customer to pay.",
    );
  });

  test("a recent delivery moves stock, an old one does not", async () => {
    const recent = harness();
    recent.change({ orderStatus: "DELIVERED", deliveredAt: new Date() });
    await recent.bridge.onOrderChanged("order-1");
    expect(recent.movements).toHaveLength(1);

    const old = harness();
    old.change({
      orderStatus: "DELIVERED",
      deliveredAt: new Date("2025-01-01T00:00:00Z"),
    });
    await old.bridge.onOrderChanged("order-1");
    expect(old.sent).toHaveLength(1);
    expect(old.movements).toHaveLength(0);
  });

  test("disputed orders stay visible to Billing Baba", () => {
    expect(mapNwOrderStatusToBb("DISPUTED", false)).toBe("accepted");
    expect(isWithinStockBackfillWindow(null)).toBe(true);
  });

  test("server listeners hear order events of every vendor", () => {
    const heard: string[] = [];
    const unsubscribe = vendorOpsHub.subscribeAll((event) =>
      heard.push(event.orderId),
    );
    const event = {
      type: "order.updated" as const,
      orderStatus: "EXPIRED",
      paymentStatus: "PENDING",
    };
    vendorOpsHub.publish({ ...event, vendorId: "a", orderId: "1" });
    unsubscribe();
    vendorOpsHub.publish({ ...event, vendorId: "b", orderId: "2" });
    expect(heard).toEqual(["1"]);
  });
});
