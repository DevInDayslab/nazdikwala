import { z } from "zod";

const uuidSchema = z.string().uuid();

export const syncEventEnvelopeSchema = z.object({
  schema_version: z.literal(1),
  event_id: uuidSchema,
  event_type: z.string().min(1),
  integration_id: uuidSchema,
  occurred_at: z.string(),
  origin_system: z.enum(["BILLING_BABA", "NAZDIKWALA"]).optional(),
  origin_entity_id: uuidSchema.optional(),
  origin_revision: z.string().optional(),
  causation_event_id: uuidSchema.nullable().optional(),
  echo_suppress_key: z.string().optional(),
  idempotency_key: uuidSchema.optional(),
  correlation_id: z.string().optional(),
  data: z.record(z.string(), z.unknown()),
});

export const availabilitySignalSchema = z.object({
  schema_version: z.literal(1),
  integration_id: uuidSchema,
  billing_baba_item_id: uuidSchema,
  available_to_sell_quantity: z.string(),
  base_unit: z.string().optional(),
  marketplace_godown_policy: z.string().optional(),
  computed_at: z.string().optional(),
  stale_after: z.string().nullable().optional(),
});

export const reservationCreateBodySchema = z.object({
  schema_version: z.literal(1),
  integration_id: uuidSchema,
  product_id: uuidSchema,
  quantity: z.number().positive(),
  nazdikwala_order_id: uuidSchema.optional(),
  expires_at: z.string(),
  idempotency_key: uuidSchema,
});

export const pricingSettingsPatchSchema = z
  .object({
    schema_version: z.literal(1),
    default_marketplace_pricing_source: z
      .enum(["BILLING_BABA", "NAZDIKWALA"])
      .optional(),
    auto_mark_out_of_stock_when_zero: z.boolean().optional(),
    idempotency_key: uuidSchema,
  })
  .refine(
    (data) =>
      data.default_marketplace_pricing_source !== undefined ||
      data.auto_mark_out_of_stock_when_zero !== undefined,
    { message: "At least one settings field required" },
  );

export const priceReconcileBodySchema = z.object({
  schema_version: z.literal(1),
  scope: z.enum(["INHERIT_DEFAULT_ONLY", "SINGLE_MAPPING"]),
  entity_mapping_id: uuidSchema.nullable().optional(),
  idempotency_key: uuidSchema,
});

export const bbOrderWebhookSchema = z.object({
  schema_version: z.literal(1),
  event_id: uuidSchema,
  event_type: z.string(),
  integration_id: uuidSchema,
  occurred_at: z.string(),
  data: z.record(z.string(), z.unknown()),
});
