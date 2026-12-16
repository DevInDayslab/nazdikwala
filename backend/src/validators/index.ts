import { adBannerDesignSchema } from "./ad-banner.js";
import { z } from "zod";

const DEFAULT_DISCOVERY_LAT = Number.parseFloat(process.env.SEED_LAT ?? "23.2599");
const DEFAULT_DISCOVERY_LNG = Number.parseFloat(process.env.SEED_LNG ?? "77.4126");

/** Parse query-string numbers without turning missing values into NaN. */
function queryNumber(schema: z.ZodNumber = z.number()) {
  return z.preprocess((value) => {
    if (value === undefined || value === null || value === "") {
      return undefined;
    }
    const numeric = typeof value === "number" ? value : Number(String(value).trim());
    return Number.isFinite(numeric) ? numeric : value;
  }, schema);
}

/** Vendor delivery / visit charge in rupees. 0 is free. */
export const MAX_VENDOR_DELIVERY_FEE_RUPEES = 500;

const vendorDeliveryFeeSchema = z.coerce
  .number()
  .min(0)
  .max(MAX_VENDOR_DELIVERY_FEE_RUPEES);

/** Absolute http(s) URLs or API-relative media paths (`/v1/media/...`). */
const httpOrMediaPath = z
  .string()
  .trim()
  .min(1)
  .refine(
    (value) => value.startsWith("/") || /^https?:\/\//i.test(value),
    { message: "Invalid url" },
  );

export const phoneSchema = z
  .string()
  .trim()
  .regex(/^\+?[0-9]{10,15}$/, "Invalid phone number");

export const otpRequestBodySchema = z.object({
  phone: phoneSchema,
  channel: z.enum(["sms", "whatsapp"]).optional(),
});

export const otpVerifyBodySchema = z.object({
  phone: phoneSchema,
  otp: z.string().trim().min(4).max(6),
  name: z.string().trim().min(1).max(255).optional(),
});

export const authLoginBodySchema = z.object({
  access_token: z.string().trim().min(1, "access_token is required"),
  phone: z
    .string()
    .trim()
    .regex(/^\d{10}$/, "Phone must be a 10-digit mobile number"),
});

export const googleLoginBodySchema = z.object({
  idToken: z.string().trim().min(1, "idToken is required"),
  phone: z
    .string()
    .trim()
    .regex(/^\d{10}$/, "Phone must be a 10-digit mobile number")
    .optional(),
});

export const appleLoginBodySchema = z.object({
  idToken: z.string().trim().min(1, "idToken is required"),
  phone: z
    .string()
    .trim()
    .regex(/^\d{10}$/, "Phone must be a 10-digit mobile number")
    .optional(),
  name: z.string().trim().max(255).optional(),
  email: z.string().trim().email().max(255).optional(),
});

export const adminPasswordLoginBodySchema = z.object({
  identifier: z.string().trim().min(1, "Email or username is required"),
  password: z.string().min(1, "Password is required"),
});

export const vendorOtpVerifyBodySchema = z.object({
  phone: z
    .string()
    .trim()
    .regex(/^\d{10}$/, "Phone must be a 10-digit mobile number"),
  otp: z.string().trim().min(4).max(6),
});

export const phoneCheckBodySchema = z.object({
  phone: z
    .string()
    .trim()
    .regex(/^\d{10}$/, "Phone must be a 10-digit mobile number"),
});

export const vendorCoverMediaSchema = z
  .array(
    z.object({
      type: z.enum(["IMAGE", "VIDEO"]),
      url: httpOrMediaPath,
    }),
  )
  .max(6);

export const createVendorBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  latitude: z.coerce.number().min(-90).max(90),
  longitude: z.coerce.number().min(-180).max(180),
  locality: z.string().trim().max(255).optional(),
  address: z.string().trim().max(500).optional(),
  categorySlug: z.string().trim().max(128).optional(),
  customCategoryLabel: z.string().trim().max(255).optional(),
  vendorKind: z.enum(["SHOP", "SERVICE_PROVIDER"]).optional(),
  coverImageUrl: httpOrMediaPath.optional(),
  imageUrl: httpOrMediaPath.optional(),
  supportsDelivery: z.boolean().optional(),
  deliveryFee: vendorDeliveryFeeSchema.optional(),
  supportsBooking: z.boolean().optional(),
  upiId: z.string().trim().max(128).optional(),
  upiQrUrl: httpOrMediaPath.optional(),
  fssaiLicense: z.string().trim().max(32).optional(),
  openTime: z.string().trim().max(20).optional(),
  closeTime: z.string().trim().max(20).optional(),
  operatingHours: z
    .array(
      z.object({
        dayOfWeek: z.number().int().min(0).max(6),
        opensAt: z.string().trim().max(5),
        closesAt: z.string().trim().max(5),
        isClosed: z.boolean(),
      }),
    )
    .optional(),
});

export const refreshBodySchema = z.object({
  refreshToken: z.string().min(10),
});

export const paginationQuerySchema = z.object({
  limit: z.coerce.number().int().min(1).max(100).default(20),
  cursor: z.string().optional(),
});

export const discoveryQuerySchema = paginationQuerySchema.extend({
  lat: queryNumber(z.number().min(-90).max(90)).default(DEFAULT_DISCOVERY_LAT),
  lng: queryNumber(z.number().min(-180).max(180)).default(DEFAULT_DISCOVERY_LNG),
  radiusMeters: z.coerce.number().int().min(50).max(50000).default(5000),
  query: z.string().trim().optional(),
  category: z.string().trim().optional(),
  vendorKind: z.enum(["SHOP", "SERVICE_PROVIDER"]).optional(),
  openNow: z.coerce.boolean().optional(),
  lateNight: z.coerce.boolean().optional(),
  minRating: queryNumber(z.number().min(0).max(5)).optional(),
  sortBy: z.enum(["nearby", "topRated"]).optional(),
  surface: z.enum(["home", "search"]).optional(),
  limit: z.coerce.number().int().min(1).max(100).default(100),
});

export const feedQuerySchema = z.object({
  lat: queryNumber(z.number().min(-90).max(90)).default(DEFAULT_DISCOVERY_LAT),
  lng: queryNumber(z.number().min(-180).max(180)).default(DEFAULT_DISCOVERY_LNG),
  radiusMeters: z.coerce.number().int().min(50).max(50000).default(5000),
  type: z
    .enum(["all", "shops", "products", "food", "services"])
    .default("all"),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  cursor: z.string().max(200).optional(),
});

export const vendorIdParamsSchema = z.object({
  vendorId: z.string().uuid(),
});

export const nazdikwalaIdParamsSchema = z.object({
  nazdikwalaId: z.string().trim().min(3),
});

export const productIdParamsSchema = z.object({
  productId: z.string().uuid(),
});

export const productCodeParamsSchema = z.object({
  code: z.string().trim().length(8),
});

export const productDetailQuerySchema = z.object({
  lat: queryNumber(z.number().min(-90).max(90)).optional(),
  lng: queryNumber(z.number().min(-180).max(180)).optional(),
  radiusMeters: z.coerce.number().int().min(50).max(50000).optional(),
});

export const orderIdParamsSchema = z.object({
  orderId: z.string().uuid(),
});

export const addressIdParamsSchema = z.object({
  addressId: z.string().uuid(),
});

export const cartPutBodySchema = z.object({
  vendorId: z.string().uuid(),
  items: z
    .array(
      z.object({
        productId: z.string().uuid(),
        quantity: z.number().int().min(1).max(99),
      }),
    )
    .default([]),
});

export const addressBodySchema = z.object({
  label: z.string().trim().min(1).max(100),
  addressLine: z.string().trim().min(1),
  landmark: z.string().trim().max(255).optional(),
  city: z.string().trim().min(1).max(100),
  state: z.string().trim().max(100).optional(),
  postalCode: z.string().trim().min(1).max(20),
  latitude: z.coerce.number().optional(),
  longitude: z.coerce.number().optional(),
  isDefault: z.boolean().optional(),
});

export const profileUpdateBodySchema = z.object({
  name: z.string().trim().min(1).max(255).optional(),
  email: z.string().trim().email().optional(),
  gender: z.string().trim().max(50).optional(),
  dateOfBirth: z.coerce.date().optional(),
  profileImageUrl: httpOrMediaPath.optional(),
  orderUpdatesEnabled: z.boolean().optional(),
  offersEnabled: z.boolean().optional(),
  smsAlertsEnabled: z.boolean().optional(),
});

export const createOrderBodySchema = z.object({
  vendorId: z.string().uuid(),
  fulfillmentType: z.enum([
    "SELF_PICKUP",
    "VENDOR_DELIVERY",
    "PARTNER_DELIVERY",
  ]),
  paymentMode: z.enum(["RAZORPAY", "DIRECT_UPI", "COD"]),
  customerAddressId: z.string().uuid().optional(),
  customerNotes: z.string().trim().max(500).optional(),
  couponCode: z.string().trim().max(64).optional(),
  fastDelivery: z.boolean().optional(),
});

export const couponValidateBodySchema = z.object({
  code: z.string().trim().min(1).max(64),
  vendorId: z.string().uuid(),
  subtotalMinor: z.number().int().min(0),
  deliveryFeeMinor: z.number().int().min(0).optional(),
  paymentMode: z.enum(["RAZORPAY", "DIRECT_UPI", "COD"]),
});

export const razorpayVerifyBodySchema = z.object({
  orderId: z.string().uuid(),
  razorpayOrderId: z.string().trim().min(1),
  razorpayPaymentId: z.string().trim().min(1),
  razorpaySignature: z.string().trim().optional().default(""),
});

export const walletTopUpBodySchema = z.object({
  amountMinor: z.number().int().min(10000).max(500000),
});

export const walletTopUpVerifyBodySchema = z.object({
  razorpayOrderId: z.string().trim().min(1),
  razorpayPaymentId: z.string().trim().min(1),
  razorpaySignature: z.string().trim().optional().default(""),
});

export const subscriptionVerifyBodySchema = z.object({
  razorpaySubscriptionId: z.string().trim().min(1),
  razorpayPaymentId: z.string().trim().min(1),
  razorpaySignature: z.string().trim().min(1),
});

export const appleSubscriptionVerifyBodySchema = z.object({
  transactionId: z.string().trim().min(1).max(64),
});

export const adminDisputeResolveBodySchema = z.object({
  resolution: z.enum(["confirm_payment", "cancel_order"]),
  notes: z.string().trim().max(1000).optional(),
});

export const reviewBodySchema = z.object({
  rating: z.number().int().min(1).max(5),
  comment: z.string().trim().max(1000).optional(),
});

export const ordersListQuerySchema = paginationQuerySchema.extend({
  status: z.enum(["active", "past", "all"]).default("all"),
});

export const categoriesQuerySchema = z.object({
  vendorKind: z.enum(["SHOP", "SERVICE_PROVIDER"]).optional(),
});

export const vendorCatalogueQuerySchema = paginationQuerySchema.extend({
  sectionId: z.string().uuid().optional(),
});

export const vendorServicesQuerySchema = paginationQuerySchema.extend({
  sectionId: z.string().uuid().optional(),
});

export const vendorProductsQuerySchema = z.object({
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const searchQuerySchema = paginationQuerySchema.extend({
  q: z.string().trim().min(1),
  lat: z.coerce.number().optional(),
  lng: z.coerce.number().optional(),
});

export const orderRejectBodySchema = z.object({
  reason: z.string().trim().max(500).optional(),
});

const MAX_VENDOR_DELIVERY_FEE_MINOR = MAX_VENDOR_DELIVERY_FEE_RUPEES * 100;

/** Empty body keeps the onboarding default already stored on the order. */
export const orderAcceptBodySchema = z.preprocess(
  (value) => value ?? {},
  z.object({
    deliveryFeeMinor: z
      .number()
      .int()
      .min(0)
      .max(MAX_VENDOR_DELIVERY_FEE_MINOR)
      .optional(),
  }),
);

export const orderStatusBodySchema = z.object({
  toStatus: z.enum([
    "PACKING",
    "OUT_FOR_DELIVERY",
    "DELIVERED",
    "COMPLETED",
  ]),
});

export const orderCancelBodySchema = z.object({
  reason: z.string().trim().max(500).optional(),
});

export const paymentConfirmationBodySchema = z.object({
  role: z.enum(["customer", "vendor"]),
  vendorId: z.string().uuid().optional(),
  screenshotAssetId: z.string().uuid().optional().nullable(),
  outcome: z.enum(["received", "denied"]).optional(),
  reason: z.string().trim().max(500).optional(),
});

export const mediaUploadIntentBodySchema = z.object({
  purpose: z
    .enum([
      "payment_screenshot",
      "product_image",
      "profile_image",
      "vendor_banner",
      "visual_search",
      "upi_qr",
      "listing_image",
      "story_video",
      "generic",
    ])
    .default("generic"),
  contentType: z.string().trim().min(3).max(128),
  byteSize: z.number().int().positive().max(8 * 1024 * 1024).optional(),
});

export const mediaAssetParamsSchema = z.object({
  assetId: z.string().uuid(),
});

export const vendorOrderParamsSchema = z.object({
  vendorId: z.string().uuid(),
  orderId: z.string().uuid(),
});

export const vendorProductParamsSchema = z.object({
  productId: z.string().uuid(),
});

export const vendorCatalogSectionBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  imageUrl: httpOrMediaPath.optional(),
});

export const vendorCatalogSectionUpdateBodySchema = z
  .object({
    name: z.string().trim().min(1).max(255).optional(),
    imageUrl: httpOrMediaPath.nullable().optional(),
  })
  .refine(
    (body) => body.name !== undefined || body.imageUrl !== undefined,
    { message: "At least one field is required" },
  );

export const vendorCatalogSectionReorderBodySchema = z.object({
  sectionIds: z.array(z.string().uuid()).min(1),
});

export const vendorCatalogSectionParamsSchema = z.object({
  sectionId: z.string().uuid(),
});

export const updateVendorBodySchema = z.object({
  name: z.string().trim().min(1).max(255).optional(),
  description: z.string().trim().max(2000).optional(),
  locality: z.string().trim().max(255).optional(),
  address: z.string().trim().max(500).optional(),
  city: z.string().trim().max(100).optional(),
  latitude: z.coerce.number().min(-90).max(90).optional(),
  longitude: z.coerce.number().min(-180).max(180).optional(),
  coverImageUrl: httpOrMediaPath.optional(),
  imageUrl: httpOrMediaPath.optional(),
  coverMedia: vendorCoverMediaSchema.optional(),
  about: z.string().trim().max(2000).optional(),
  categorySlug: z.string().trim().max(128).optional(),
  customCategoryLabel: z.string().trim().max(255).optional(),
  fssaiLicense: z.string().trim().max(32).optional(),
  supportsDelivery: z.boolean().optional(),
  deliveryFee: vendorDeliveryFeeSchema.optional(),
  supportsBooking: z.boolean().optional(),
  isLateNight: z.boolean().optional(),
  orderPopupAlertsEnabled: z.boolean().optional(),
  orderInboxNotificationsEnabled: z.boolean().optional(),
  openTime: z.string().trim().max(20).optional(),
  closeTime: z.string().trim().max(20).optional(),
  whatsappNumber: z.string().trim().max(20).optional(),
});

export const vendorStatusBodySchema = z.object({
  operationalStatus: z.enum(["OPEN", "CLOSED", "BUSY"]),
});

export const vendorOperatingHoursBodySchema = z.object({
  operatingHours: z
    .array(
      z.object({
        dayOfWeek: z.number().int().min(0).max(6),
        opensAt: z.string().trim().max(5),
        closesAt: z.string().trim().max(5),
        isClosed: z.boolean(),
      }),
    )
    .min(1),
});

export const vendorPaymentProfileBodySchema = z.object({
  paymentFlow: z.enum(["RAZORPAY", "DIRECT_UPI", "COD"]),
  upiId: z.string().trim().max(128).optional(),
  upiQrUrl: httpOrMediaPath.nullable().optional(),
});

export const vendorProductCreateBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  priceMinor: z.number().int().min(0),
  mrpMinor: z.number().int().min(0),
  description: z.string().trim().max(2000).optional(),
  subtitle: z.string().trim().max(255).optional(),
  imageUrl: httpOrMediaPath.optional(),
  galleryImageUrls: z.array(httpOrMediaPath).max(5).optional(),
  quantityLabel: z.string().trim().max(64).optional(),
  catalogSectionId: z.string().uuid().optional(),
  sectionName: z.string().trim().max(255).optional(),
  isVeg: z.boolean().optional(),
  supportsPickup: z.boolean().optional(),
  supportsDelivery: z.boolean().optional(),
  deliveryFeeMinor: z.number().int().min(0).optional(),
  isAvailable: z.boolean().optional(),
  quantity: z.number().int().min(0).optional(),
  masterProductId: z.string().uuid().optional(),
  requiresPreparation: z.boolean().optional(),
});

export const vendorDeliveryContactBodySchema = z.object({
  name: z.string().trim().min(1).max(100),
  phone: z.string().trim().min(10).max(20),
});

export const vendorDeliveryContactParamsSchema = z.object({
  contactId: z.string().uuid(),
});

export const vendorProductUpdateBodySchema = vendorProductCreateBodySchema
  .omit({ quantity: true })
  .partial()
  .extend({
    catalogSectionId: z.string().uuid().nullable().optional(),
    masterProductId: z.string().uuid().nullable().optional(),
  });

export const vendorProductAvailabilityBodySchema = z.object({
  isAvailable: z.boolean(),
});

export const vendorProductInventoryBodySchema = z.object({
  quantity: z.number().int().min(0).optional(),
  isAvailable: z.boolean().optional(),
});

export const vendorOrdersListQuerySchema = paginationQuerySchema.extend({
  status: z.enum(["pending", "active", "completed", "all"]).default("active"),
});

export const vendorRiderBodySchema = z.object({
  riderName: z.string().trim().min(1).max(100),
  riderPhone: z.string().trim().min(10).max(20),
});

export const vendorCouponCreateBodySchema = z.object({
  code: z.string().trim().min(3).max(64),
  discountType: z.enum(["PERCENTAGE", "FIXED_AMOUNT", "FREE_DELIVERY"]),
  discountValue: z.coerce.number().min(0),
  maximumDiscount: z.coerce.number().min(0).optional(),
  minimumOrderValue: z.coerce.number().min(0).optional(),
  usageLimit: z.number().int().min(1).optional(),
  perUserLimit: z.number().int().min(1).optional(),
  startsAt: z.coerce.date().optional(),
  expiresAt: z.coerce.date().optional(),
  label: z.string().trim().max(128).optional(),
});

export const vendorCouponStatusBodySchema = z.object({
  isActive: z.boolean(),
});

export const conversationIdParamsSchema = z.object({
  conversationId: z.string().uuid(),
});

export const createConversationBodySchema = z
  .object({
    vendorId: z.string().uuid().optional(),
    orderId: z.string().uuid().optional(),
  })
  .refine((value) => Boolean(value.vendorId || value.orderId), {
    message: "vendorId or orderId is required",
  });

export const sendMessageBodySchema = z
  .object({
    body: z.string().trim().min(1).max(4000).optional(),
    mediaAssetId: z.string().uuid().optional(),
  })
  .refine((value) => Boolean(value.body || value.mediaAssetId), {
    message: "body or mediaAssetId is required",
  });

export const jobsListQuerySchema = z.object({
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radiusMeters: z.coerce.number().int().min(50).max(50000).default(50000),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

export const createJobBodySchema = z.object({
  title: z.string().trim().min(3).max(255),
  description: z.string().trim().max(2000).optional(),
  employmentType: z.string().trim().max(64).optional(),
  salaryMinMinor: z.number().int().min(0).optional(),
  salaryMaxMinor: z.number().int().min(0).max(2_000_000).optional(),
  location: z.string().trim().max(255).optional(),
  expiresAt: z.string().datetime().optional(),
});

export const jobIdParamsSchema = z.object({
  jobId: z.string().uuid(),
});

export const jobApplicationBodySchema = z.object({
  message: z.string().trim().max(1000).optional(),
});

export const jobApplicationIdParamsSchema = z.object({
  jobId: z.string().uuid(),
  applicationId: z.string().uuid(),
});

export const jobApplicationStatusBodySchema = z.object({
  status: z.enum(["VIEWED", "REJECTED", "ACCEPTED"]),
});

export const bookingIdParamsSchema = z.object({
  bookingId: z.string().uuid(),
});

export const createTableBookingBodySchema = z.object({
  vendorId: z.string().uuid(),
  bookingDate: z
    .string()
    .trim()
    .regex(/^\d{4}-\d{2}-\d{2}$/, "bookingDate must be YYYY-MM-DD"),
  bookingTime: z.string().trim().min(1).max(32),
  guestCount: z.number().int().min(1).max(20),
  estimatedAmountMinor: z.number().int().min(0).optional(),
  notes: z.string().trim().max(500).optional(),
});

export const reportCreateBodySchema = z
  .object({
    vendorId: z.string().uuid().optional(),
    productId: z.string().uuid().optional(),
    orderId: z.string().uuid().optional(),
    reportedUserId: z.string().uuid().optional(),
    reason: z.enum([
      "fraud",
      "fake_listing",
      "poor_service",
      "wrong_items",
      "harassment",
      "other",
    ]),
    details: z.string().trim().max(2000).optional(),
  })
  .superRefine((body, ctx) => {
    const customerTarget = Boolean(body.vendorId || body.productId);
    const vendorCustomerTarget = Boolean(
      body.reportedUserId ||
        (body.orderId && !body.vendorId && !body.productId),
    );
    if (customerTarget && vendorCustomerTarget) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message:
          "Use either vendor/product targets or customer/order targets, not both",
      });
    }
    if (!customerTarget && !vendorCustomerTarget) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message:
          "vendorId or productId is required for vendor reports; reportedUserId or orderId for customer reports",
      });
    }
  });

export const reportIdParamsSchema = z.object({
  reportId: z.string().uuid(),
});

export const reportResolveBodySchema = z.object({
  status: z.enum(["REVIEWING", "RESOLVED", "DISMISSED"]),
  adminNotes: z.string().trim().max(2000).optional(),
});

export const adminVendorVerificationBodySchema = z.object({
  status: z.enum(["VERIFIED", "REJECTED", "SUSPENDED"]),
  notes: z.string().trim().max(2000).optional(),
});

export const deviceRegisterBodySchema = z.object({
  fcmToken: z.string().trim().min(10),
  platform: z.enum(["ios", "android", "web"]),
  appVersion: z.string().trim().max(32).optional(),
});

export const serviceBookingCreateBodySchema = z.object({
  serviceId: z.string().uuid(),
  bookingDate: z
    .string()
    .trim()
    .regex(/^\d{4}-\d{2}-\d{2}$/, "bookingDate must be YYYY-MM-DD"),
  bookingTime: z.string().trim().min(1).max(32),
  notes: z.string().trim().max(500).optional(),
});

export const serviceBookingStatusBodySchema = z.object({
  status: z.enum(["CONFIRMED", "SCHEDULED", "CANCELLED", "COMPLETED", "NO_SHOW"]),
});

export const tableBookingStatusBodySchema = z.object({
  status: z.enum(["CONFIRMED", "CANCELLED", "COMPLETED", "NO_SHOW"]),
});

export const adCampaignCreateBodySchema = z.object({
  name: z.string().trim().min(3).max(255),
  adType: z.enum([
    "SPONSORED_VENDOR",
    "SPONSORED_PRODUCT",
    "CATEGORY_BOOST",
    "JOB_BOOST",
    "HOMEPAGE_BANNER",
  ]),
  productId: z.string().uuid().optional(),
  categoryId: z.string().uuid().optional(),
  jobId: z.string().uuid().optional(),
  title: z.string().trim().min(1).max(255).optional(),
  imageUrl: httpOrMediaPath.optional(),
  design: adBannerDesignSchema.optional(),
  budgetMinor: z.number().int().min(100),
  dailyBudgetMinor: z.number().int().min(100).optional(),
  bidAmountMinor: z.number().int().min(100),
  startsAt: z.string().datetime(),
  endsAt: z.string().datetime().optional(),
  submit: z.boolean().optional(),
});

export const adCampaignUpdateBodySchema = z.object({
  name: z.string().trim().min(3).max(255).optional(),
  budgetMinor: z.number().int().min(100).optional(),
  dailyBudgetMinor: z.number().int().min(100).optional(),
  bidAmountMinor: z.number().int().min(100).optional(),
  startsAt: z.string().datetime().optional(),
  endsAt: z.string().datetime().nullable().optional(),
  title: z.string().trim().min(1).max(255).optional(),
  imageUrl: httpOrMediaPath.nullable().optional(),
  design: adBannerDesignSchema.optional(),
});

export const adCampaignIdParamsSchema = z.object({
  id: z.string().uuid(),
});

export const adPlacementQuerySchema = z.object({
  lat: queryNumber().optional(),
  lng: queryNumber().optional(),
  query: z.string().trim().max(120).optional(),
  categoryId: z.string().uuid().optional(),
  category: z.string().trim().max(128).optional(),
  limit: queryNumber(z.number().int().min(1).max(10)).optional(),
  /** Set by apps that can draw a designed banner as it is. */
  designed: z.enum(["1"]).optional(),
});

export const adTrackingQuerySchema = z.object({
  placement: z.enum(["home", "search", "category", "jobs"]).optional(),
  categoryId: z.string().uuid().optional(),
  lat: queryNumber().optional(),
  lng: queryNumber().optional(),
  query: z.string().trim().max(120).optional(),
});

export const adminAdCampaignReviewBodySchema = z.object({
  action: z.enum(["APPROVE", "REJECT"]),
  reason: z.string().trim().max(500).optional(),
});

export const adIdParamsSchema = z.object({
  id: z.string().uuid(),
});

export const bulkAvailabilityBodySchema = z.object({
  catalogSectionId: z.string().uuid().optional(),
  categoryId: z.string().uuid().optional(),
  isAvailable: z.boolean(),
});

export const visualSearchBodySchema = z.object({
  imageAssetId: z.string().uuid(),
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
  radiusMeters: z.coerce.number().int().min(50).max(50000).default(5000),
});

export const deliveryAssignmentBodySchema = z.object({
  partnerId: z.string().uuid().optional(),
});

export const deliveryRejectBodySchema = z.object({
  reason: z.string().trim().max(500).optional(),
});

export const deliveryFailBodySchema = z.object({
  reason: z.string().trim().max(500).optional(),
});

export const deliveryProfileBodySchema = z.object({
  name: z.string().trim().min(1).max(255).optional(),
  vehicleType: z.string().trim().max(64).optional(),
});

export const deliveryAvailabilityBodySchema = z.object({
  availabilityStatus: z.enum(["ONLINE", "OFFLINE"]),
});

export const deliveryIdParamsSchema = z.object({
  deliveryId: z.string().uuid(),
});

export const orderDisputeBodySchema = z.object({
  reason: z.string().trim().min(3).max(1000),
});

export const orderRefundConfirmBodySchema = z.object({
  notes: z.string().trim().max(1000).optional(),
});

export const imageEnhanceBodySchema = z.object({
  assetId: z.string().uuid(),
  kind: z.enum(["product", "dish", "service"]).optional(),
});

export const masterProductsListQuerySchema = z.object({
  categorySlug: z.string().trim().max(128).optional(),
  q: z.string().trim().max(120).optional(),
  kind: z.enum(["product", "dish", "service"]).optional(),
});

export const masterProductsSearchQuerySchema = z.object({
  q: z.string().trim().max(120).optional(),
  categorySlug: z.string().trim().max(128).optional(),
});

export const vendorServiceCreateBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  priceMinor: z.number().int().min(0),
  description: z.string().trim().max(2000).optional(),
  imageUrl: httpOrMediaPath.optional(),
  durationMinutes: z.number().int().min(1).max(24 * 60).optional(),
  catalogSectionId: z.string().uuid().optional(),
  sectionName: z.string().trim().max(255).optional(),
  isAvailable: z.boolean().optional(),
  masterProductId: z.string().uuid().optional(),
});

export const vendorServiceUpdateBodySchema = vendorServiceCreateBodySchema
  .partial()
  .extend({
    catalogSectionId: z.string().uuid().nullable().optional(),
    durationMinutes: z.number().int().min(1).max(24 * 60).nullable().optional(),
  });

export const vendorServiceParamsSchema = z.object({
  serviceId: z.string().uuid(),
});

export const eventTicketCreateBodySchema = z.object({
  quantity: z.number().int().min(1).max(10).optional().default(1),
});

export const ticketIdParamsSchema = z.object({
  ticketId: z.string().uuid(),
});

export const ticketScanBodySchema = z.object({
  payload: z.string().trim().min(8).max(200),
});

export const eventIdParamsSchema = z.object({
  eventId: z.string().uuid(),
});

export const userIdParamsSchema = z.object({
  userId: z.string().uuid(),
});

export const deliveryPartnerIdParamsSchema = z.object({
  partnerId: z.string().uuid(),
});

export const couponIdParamsSchema = z.object({
  couponId: z.string().uuid(),
});

export const adminPaginationQuerySchema = z.object({
  limit: queryNumber(z.number().int().min(1).max(100)).optional(),
  offset: queryNumber(z.number().int().min(0)).optional(),
});

export const adminCustomListingsQuerySchema = adminPaginationQuerySchema.extend({
  kind: z.enum(["product", "service"]).default("product"),
});

export const adminCustomListingReviewBodySchema = z.object({
  action: z.enum(["clear", "add_to_master"]),
  kind: z.enum(["product", "service"]).optional().default("product"),
});

export const customListingIdParamsSchema = z.object({
  listingId: z.string().uuid(),
});

export const adminUsersQuerySchema = adminPaginationQuerySchema.extend({
  search: z.string().trim().max(120).optional(),
  role: z.enum(["CUSTOMER", "VENDOR", "DELIVERY_PARTNER"]).optional(),
  isActive: z
    .enum(["true", "false"])
    .optional()
    .transform((v) => v === undefined ? undefined : v === "true"),
});

export const adminVendorsQuerySchema = adminPaginationQuerySchema.extend({
  search: z.string().trim().max(120).optional(),
  verificationStatus: z
    .enum(["PENDING", "VERIFIED", "REJECTED", "SUSPENDED"])
    .optional(),
  operationalStatus: z.enum(["OPEN", "CLOSED", "BUSY"]).optional(),
});

export const adminOrdersQuerySchema = adminPaginationQuerySchema.extend({
  search: z.string().trim().max(64).optional(),
  orderStatus: z.string().trim().max(64).optional(),
  paymentStatus: z.string().trim().max(64).optional(),
  paymentMode: z.enum(["RAZORPAY", "DIRECT_UPI", "COD"]).optional(),
  vendorId: z.string().uuid().optional(),
  userId: z.string().uuid().optional(),
});

export const adminPaymentsQuerySchema = adminPaginationQuerySchema.extend({
  status: z.string().trim().max(64).optional(),
  paymentMode: z.enum(["RAZORPAY", "DIRECT_UPI", "COD"]).optional(),
});

export const adminDeliveryPartnersQuerySchema = adminPaginationQuerySchema.extend({
  verificationStatus: z
    .enum(["PENDING", "VERIFIED", "REJECTED", "SUSPENDED"])
    .optional(),
  availabilityStatus: z.enum(["ONLINE", "OFFLINE", "SUSPENDED"]).optional(),
});

export const adminAdCampaignsQuerySchema = adminPaginationQuerySchema.extend({
  status: z
    .enum(["DRAFT", "PENDING", "ACTIVE", "PAUSED", "COMPLETED", "REJECTED"])
    .optional(),
  vendorId: z.string().uuid().optional(),
});

export const adminCouponsQuerySchema = adminPaginationQuerySchema.extend({
  fundingSource: z.enum(["PLATFORM", "VENDOR"]).optional(),
  isActive: z
    .enum(["true", "false"])
    .optional()
    .transform((v) => v === undefined ? undefined : v === "true"),
  vendorId: z.string().uuid().optional(),
});

export const adminMasterProductsQuerySchema = adminPaginationQuerySchema.extend({
  search: z.string().trim().max(120).optional(),
  categorySlug: z.string().trim().max(128).optional(),
});

export const adminCategoryBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  vendorKind: z.enum(["SHOP", "SERVICE_PROVIDER"]).optional().default("SHOP"),
  slug: z
    .string()
    .trim()
    .min(1)
    .max(128)
    .regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/)
    .optional(),
  icon: z.string().trim().max(128).optional(),
  imageUrl: httpOrMediaPath.optional(),
});

export const adminCategoryPatchBodySchema = z
  .object({
    name: z.string().trim().min(1).max(255).optional(),
    vendorKind: z.enum(["SHOP", "SERVICE_PROVIDER"]).optional(),
    icon: z.string().trim().max(128).nullable().optional(),
    imageUrl: httpOrMediaPath.nullable().optional(),
    isActive: z.boolean().optional(),
  })
  .refine(
    (value) =>
      value.name !== undefined ||
      value.vendorKind !== undefined ||
      value.icon !== undefined ||
      value.imageUrl !== undefined ||
      value.isActive !== undefined,
    { message: "At least one field is required" },
  );

const homeBannerFields = {
  title: z.string().trim().min(1).max(120),
  imageUrl: httpOrMediaPath,
  backgroundColor: z.string().regex(/^#[0-9a-fA-F]{6}$/),
  // A screen inside the customer app, such as /home/shops.
  link: z
    .string()
    .max(255)
    .regex(/^\/(?!\/)[\w\-/?=&]*$/)
    .nullable()
    .optional(),
  sortOrder: z.number().int().min(0).max(999).optional(),
  isActive: z.boolean().optional(),
};

export const adminHomeBannerBodySchema = z.object(homeBannerFields);

export const adminHomeBannerPatchBodySchema = z
  .object(homeBannerFields)
  .partial()
  .refine((value) => Object.keys(value).length > 0, {
    message: "At least one field is required",
  });

export const homeBannerIdParamsSchema = z.object({
  bannerId: z.string().uuid(),
});

export const categoryIdParamsSchema = z.object({
  categoryId: z.string().uuid(),
});

const adminMasterProductFields = {
  brand: z.string().trim().max(128).nullable().optional(),
  section: z.string().trim().max(128).nullable().optional(),
  kind: z.enum(["product", "dish", "service"]).optional(),
  suggestedMrpMinor: z.number().int().min(0).max(10_000_000).nullable().optional(),
  quantityLabel: z.string().trim().max(64).nullable().optional(),
  isVeg: z.boolean().nullable().optional(),
  description: z.string().trim().max(2000).nullable().optional(),
  imageUrl: httpOrMediaPath.nullable().optional(),
  isActive: z.boolean().optional(),
};

export const adminMasterProductBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  categorySlug: z.string().trim().min(1).max(128),
  ...adminMasterProductFields,
});

export const adminMasterProductPatchBodySchema = z
  .object({
    name: z.string().trim().min(1).max(255).optional(),
    categorySlug: z.string().trim().min(1).max(128).optional(),
    ...adminMasterProductFields,
  })
  .refine(
    (value) => Object.values(value).some((field) => field !== undefined),
    { message: "At least one field is required" },
  );

export const masterProductIdParamsSchema = z.object({
  productId: z.string().uuid(),
});

export const createMasterProductRequestBodySchema = z.object({
  name: z.string().trim().min(1).max(255),
  description: z.string().trim().min(1).max(2000),
  mrpMinor: z.number().int().min(1).max(10_000_000),
  imageUrl: httpOrMediaPath.optional(),
  categorySlug: z.string().trim().max(128).optional(),
});

export const adminMasterProductRequestsQuerySchema =
  adminPaginationQuerySchema.extend({
    status: z.enum(["PENDING", "APPROVED", "REJECTED"]).optional(),
  });

export const masterProductRequestIdParamsSchema = z.object({
  requestId: z.string().uuid(),
});

export const adminMasterProductRequestReviewBodySchema = z.object({
  status: z.enum(["APPROVED", "REJECTED"]),
  adminNotes: z.string().trim().max(2000).optional(),
});

export const adminUserStatusBodySchema = z.object({
  isActive: z.boolean(),
});

export const adminDeliveryVerificationBodySchema = z.object({
  verificationStatus: z.enum(["VERIFIED", "REJECTED", "SUSPENDED"]),
});

export const adminPlatformCouponBodySchema = z.object({
  code: z.string().trim().min(3).max(64),
  discountType: z.enum(["PERCENTAGE", "FIXED_AMOUNT", "FREE_DELIVERY"]),
  discountValue: z.string().trim().min(1),
  maximumDiscount: z.string().trim().optional(),
  minimumOrderValue: z.string().trim().optional(),
  usageLimit: z.number().int().min(1).optional(),
  perUserLimit: z.number().int().min(1).optional(),
  startsAt: z.string().datetime().optional(),
  expiresAt: z.string().datetime().optional(),
  label: z.string().trim().max(128).optional(),
});

export const adminCouponStatusBodySchema = z.object({
  isActive: z.boolean(),
});

export const adminBroadcastBodySchema = z.object({
  type: z.enum(["SYSTEM", "PROMOTION"]).optional(),
  userId: z.string().uuid().optional(),
  role: z.enum(["CUSTOMER", "VENDOR", "DELIVERY_PARTNER"]).optional(),
  title: z.string().trim().min(1).max(255),
  body: z.string().trim().min(1).max(2000),
});

const storyText = z.string().trim().max(280);

const storyOverlays = z
  .array(
    z.object({
      text: z.string().trim().min(1).max(200),
      x: z.number().min(0).max(1),
      y: z.number().min(0).max(1),
      scale: z.number().min(0.4).max(6),
      rotation: z.number().min(-7).max(7),
      color: z.string().regex(/^#[0-9A-Fa-f]{6}$/),
    }),
  )
  .max(8)
  .optional();

export const createStoryBodySchema = z.discriminatedUnion("type", [
  z.object({
    type: z.literal("text"),
    text: storyText.min(1),
    bgColor: z.string().regex(/^#[0-9A-Fa-f]{6}$/),
    overlays: storyOverlays,
  }),
  z.object({
    type: z.literal("image"),
    // Only our own uploads, never a link to somewhere else.
    imageUrl: z.string().regex(/^\/v1\/media\/[0-9a-f-]{36}\/content$/),
    text: storyText.optional(),
    overlays: storyOverlays,
  }),
  z.object({
    type: z.literal("video"),
    videoUrl: z.string().regex(/^\/v1\/media\/[0-9a-f-]{36}\/content$/),
    durationMs: z.number().int().min(500).max(65000).optional(),
    text: storyText.optional(),
    overlays: storyOverlays,
  }),
]);

export const storyIdParamsSchema = z.object({ storyId: z.string().uuid() });

export const storyFeedQuerySchema = z.object({
  following: z.enum(["true", "false"]).optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radiusMeters: z.coerce.number().int().min(100).max(50000).optional(),
});

export const createPostBodySchema = z.object({
  caption: z.string().trim().max(1000).default(""),
  // Only our own uploads, never a link to somewhere else.
  imageUrls: z
    .array(z.string().regex(/^\/v1\/media\/[0-9a-f-]{36}\/content$/))
    .min(1)
    .max(10),
});

export const postIdParamsSchema = z.object({ postId: z.string().uuid() });

export const postFeedQuerySchema = z.object({
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radiusMeters: z.coerce.number().int().min(100).max(50000).optional(),
  limit: z.coerce.number().int().min(1).max(50).optional(),
  offset: z.coerce.number().int().min(0).max(1000).optional(),
});
