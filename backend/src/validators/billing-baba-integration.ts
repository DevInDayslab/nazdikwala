import { z } from "zod";

const uuidSchema = z.string().uuid();

export const billingBabaConnectBodySchema = z.preprocess(
  (value) => value ?? {},
  z.object({
    schema_version: z.literal(1).optional(),
    schemaVersion: z.literal(1).optional(),
    external_store_id: z.string().uuid().optional(),
    externalStoreId: z.string().uuid().optional(),
    idempotency_key: uuidSchema.optional(),
    idempotencyKey: uuidSchema.optional(),
  }).transform((value) => ({
    schemaVersion: value.schema_version ?? value.schemaVersion ?? 1,
    externalStoreId: value.external_store_id ?? value.externalStoreId,
    idempotencyKey: value.idempotency_key ?? value.idempotencyKey,
  })),
);

export const billingBabaLinkPreviewBodySchema = z
  .object({
    schema_version: z.literal(1),
    link_challenge_id: uuidSchema.optional(),
    challenge_code: z.string().regex(/^\d{6}$/).optional(),
  })
  .refine(
    (data) =>
      Boolean(data.link_challenge_id?.trim()) ||
      Boolean(data.challenge_code?.trim()),
    { message: "link_challenge_id or challenge_code required" },
  );

export const billingBabaLinkCompleteBodySchema = z
  .object({
    schema_version: z.literal(1),
    qr_payload: z.string().min(1).optional(),
    link_challenge_id: uuidSchema.optional(),
    challenge_code: z.string().regex(/^\d{6}$/).optional(),
    idempotency_key: uuidSchema,
  })
  .superRefine((data, ctx) => {
    if (data.qr_payload?.trim()) {
      return;
    }
    if (!data.link_challenge_id || !data.challenge_code) {
      ctx.addIssue({
        code: "custom",
        message: "qr_payload or link_challenge_id with challenge_code required",
      });
    }
  });

export const billingBabaDisconnectBodySchema = z.object({
  schema_version: z.literal(1),
  idempotency_key: uuidSchema,
});

export const billingBabaReconnectBodySchema = z.object({
  schema_version: z.literal(1),
  idempotency_key: uuidSchema,
});

export const billingBabaResyncBodySchema = z.object({
  schema_version: z.literal(1),
  idempotency_key: uuidSchema,
});

export const billingBabaCredentialsRotateBodySchema = z.object({
  schema_version: z.literal(1),
  idempotency_key: uuidSchema,
});

export const billingBabaPartnerPingBodySchema = z.object({
  schema_version: z.literal(1),
});

const mappingStatusSchema = z.enum([
  "PENDING",
  "ACTIVE",
  "UNMAPPED",
  "CONFLICT",
  "DISABLED",
  "ARCHIVED",
]);

export const entityMappingsListQuerySchema = z.object({
  entity_type: z
    .enum(["PRODUCT_ITEM", "ORDER", "INVOICE_REF", "MEDIA_ASSET", "PARTY_CUSTOMER"])
    .optional(),
  mapping_status: mappingStatusSchema.optional(),
  cursor: uuidSchema.optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const entityMappingIdParamsSchema = z.object({
  entityMappingId: uuidSchema,
});

export const catalogReconcileRunBodySchema = z.object({
  schema_version: z.literal(1),
  idempotency_key: uuidSchema,
});

export const catalogImportCandidatesQuerySchema = z.object({
  cursor: z.string().uuid().optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

const catalogImportLineSchema = z.object({
  billing_baba_item_id: uuidSchema,
  price_minor: z.number().int().min(0).optional(),
  mrp_minor: z.number().int().min(0).optional(),
  is_available: z.boolean().optional(),
});

export const catalogImportBodySchema = z.object({
  schema_version: z.literal(1),
  idempotency_key: uuidSchema,
  items: z.array(catalogImportLineSchema).min(1).max(100),
});

export const entityMappingPatchBodySchema = z.object({
  schema_version: z.literal(1),
  mapping_status: mappingStatusSchema.optional(),
  billing_baba_item_id: uuidSchema.optional(),
  nazdikwala_product_id: uuidSchema.optional(),
  pricing: z
    .object({
      marketplace_pricing_source_override: z
        .enum(["BILLING_BABA", "NAZDIKWALA"])
        .nullable()
        .optional(),
    })
    .optional(),
  idempotency_key: uuidSchema,
});

export const partnerOrderFulfillmentBodySchema = z
  .object({
    schema_version: z.literal(1),
    to_status: z.enum(["PACKING", "OUT_FOR_DELIVERY", "DELIVERED"]).optional(),
    assign_platform_delivery: z.boolean().optional(),
  })
  .superRefine((data, ctx) => {
    const hasStatus = Boolean(data.to_status);
    const hasAssign = data.assign_platform_delivery === true;
    if (!hasStatus && !hasAssign) {
      ctx.addIssue({
        code: "custom",
        message: "to_status or assign_platform_delivery is required",
      });
    }
    if (hasStatus && hasAssign) {
      ctx.addIssue({
        code: "custom",
        message: "Provide only one of to_status or assign_platform_delivery",
      });
    }
  });

export const partnerOrderActionBodySchema = z.discriminatedUnion("action", [
  z.object({ schema_version: z.literal(1), action: z.literal("accept") }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("reject"),
    reason: z.string().trim().max(500).optional(),
  }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("set_status"),
    to_status: z.enum(["PACKING", "OUT_FOR_DELIVERY", "DELIVERED"]),
  }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("assign_delivery_partner"),
  }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("assign_rider"),
    rider_name: z.string().trim().min(1).max(100),
    rider_phone: z.string().trim().min(10).max(20),
  }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("confirm_payment"),
  }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("deny_payment"),
    reason: z.string().trim().max(500).optional(),
  }),
  z.object({
    schema_version: z.literal(1),
    action: z.literal("confirm_refund"),
  }),
]);

export const partnerOrderSnapshotsBodySchema = z.object({
  schema_version: z.literal(1),
  order_ids: z.array(z.string().uuid()).min(1).max(50),
});

/** 5 MB of image data once base64 encoded. */
const MAX_PARTNER_IMAGE_BASE64 = Math.ceil((5 * 1024 * 1024) / 3) * 4;

export const partnerSendMessageBodySchema = z
  .object({
    schema_version: z.literal(1),
    body: z.string().trim().max(2000).optional(),
    image: z
      .object({
        content_type: z.enum(["image/jpeg", "image/png", "image/webp"]),
        content_base64: z.string().min(1).max(MAX_PARTNER_IMAGE_BASE64),
      })
      .optional(),
  })
  .refine((data) => Boolean(data.body) || Boolean(data.image), {
    message: "body or image is required",
  });

export const partnerConversationParamsSchema = z.object({
  conversationId: z.string().uuid(),
});

export const partnerMessageImageParamsSchema = z.object({
  conversationId: z.string().uuid(),
  assetId: z.string().uuid(),
});
