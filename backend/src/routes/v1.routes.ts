import type { FastifyInstance } from "fastify";
import { z } from "zod";

import { authenticate, optionalAuthenticate } from "../middleware/authenticate.js";
import {
  requireVendor,
  requireVendorOwnership,
} from "../middleware/vendor-auth.js";
import type { VendorAuthenticatedRequest } from "../middleware/vendor-auth.js";
import { validateBody, validateParams, validateQuery } from "../middleware/validate.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { badRequest, notFound } from "../utils/errors.js";
import { relocateSeedData } from "../db/relocate-vendors.js";
import { messagingHub } from "../realtime/messaging-hub.js";
import { presenceHub } from "../realtime/presence-hub.js";
import { openSseStream } from "../realtime/sse.js";
import {
  addressBodySchema,
  addressIdParamsSchema,
  cartPutBodySchema,
  categoriesQuerySchema,
  couponValidateBodySchema,
  createOrderBodySchema,
  discoveryQuerySchema,
  nazdikwalaIdParamsSchema,
  orderCancelBodySchema,
  orderIdParamsSchema,
  orderRejectBodySchema,
  orderStatusBodySchema,
  ordersListQuerySchema,
  otpRequestBodySchema,
  otpVerifyBodySchema,
  authLoginBodySchema,
  createVendorBodySchema,
  paginationQuerySchema,
  paymentConfirmationBodySchema,
  mediaUploadIntentBodySchema,
  mediaAssetParamsSchema,
  productIdParamsSchema,
  profileUpdateBodySchema,
  refreshBodySchema,
  reviewBodySchema,
  searchQuerySchema,
  vendorCatalogueQuerySchema,
  vendorCouponCreateBodySchema,
  vendorIdParamsSchema,
  vendorOperatingHoursBodySchema,
  vendorOrdersListQuerySchema,
  vendorOtpVerifyBodySchema,
  vendorOrderParamsSchema,
  vendorPaymentProfileBodySchema,
  vendorProductAvailabilityBodySchema,
  vendorProductCreateBodySchema,
  vendorProductInventoryBodySchema,
  vendorProductParamsSchema,
  vendorProductUpdateBodySchema,
  vendorRiderBodySchema,
  vendorServicesQuerySchema,
  vendorStatusBodySchema,
  updateVendorBodySchema,
  conversationIdParamsSchema,
  createConversationBodySchema,
  sendMessageBodySchema,
  jobsListQuerySchema,
  createJobBodySchema,
  jobIdParamsSchema,
  jobApplicationBodySchema,
  createTableBookingBodySchema,
} from "../validators/index.js";

const paymentOrderBodySchema = z.object({ orderId: z.string().uuid() });
const notificationIdParamsSchema = z.object({
  notificationId: z.string().uuid(),
});

export async function registerV1Routes(app: FastifyInstance) {
  const services = app.services!;
  const repos = app.repos!;

  app.post(
    "/auth/login",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.auth.loginWithMsg91(body.access_token, body.phone);
    },
  );

  app.post(
    "/auth/vendor/login",
    { preHandler: validateBody(authLoginBodySchema) },
    async (request) => {
      const body = request.body as { access_token: string; phone: string };
      return services.auth.loginVendorWithMsg91(body.access_token, body.phone);
    },
  );

  app.post(
    "/auth/vendor/otp/request",
    { preHandler: validateBody(otpRequestBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.requestVendorOtp(body.phone);
    },
  );

  app.post(
    "/auth/vendor/otp/verify",
    { preHandler: validateBody(vendorOtpVerifyBodySchema) },
    async (request) => {
      const body = request.body as { phone: string; otp: string };
      return services.auth.verifyVendorOtp(body.phone, body.otp);
    },
  );

  app.post(
    "/auth/otp/request",
    { preHandler: validateBody(otpRequestBodySchema) },
    async (request) => {
      const body = request.body as { phone: string };
      return services.auth.requestOtp(body.phone);
    },
  );

  app.post(
    "/auth/otp/verify",
    { preHandler: validateBody(otpVerifyBodySchema) },
    async (request) => {
      const body = request.body as {
        phone: string;
        otp: string;
        name?: string;
      };
      return services.auth.verifyOtp(body.phone, body.otp, body.name);
    },
  );

  app.post(
    "/auth/refresh",
    { preHandler: validateBody(refreshBodySchema) },
    async (request) => {
      const body = request.body as { refreshToken: string };
      return services.auth.refresh(body.refreshToken);
    },
  );

  app.post(
    "/auth/logout",
    { preHandler: validateBody(refreshBodySchema) },
    async (request) => {
      const body = request.body as { refreshToken: string };
      return services.auth.logout(body.refreshToken);
    },
  );

  app.get("/me", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return services.auth.getMe(user.id);
  });

  app.get(
    "/vendors/me",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.getMyVendor(user.id);
    },
  );

  app.patch(
    "/vendors/me",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(updateVendorBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.updateMyVendor
      >[1];
      return services.vendor.updateMyVendor(user.id, body);
    },
  );

  app.patch(
    "/vendors/me/status",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { operationalStatus: "OPEN" | "CLOSED" | "BUSY" };
      return services.vendor.updateMyStatus(user.id, body.operationalStatus);
    },
  );

  app.put(
    "/vendors/me/operating-hours",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorOperatingHoursBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        operatingHours: Array<{
          dayOfWeek: number;
          opensAt: string;
          closesAt: string;
          isClosed: boolean;
        }>;
      };
      return services.vendor.replaceMyOperatingHours(
        user.id,
        body.operatingHours,
      );
    },
  );

  app.patch(
    "/vendors/me/payment-profile",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorPaymentProfileBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.updateMyPaymentProfile
      >[1];
      return services.vendor.updateMyPaymentProfile(user.id, body);
    },
  );

  app.get(
    "/vendors/me/dashboard",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.getDashboard(user.id);
    },
  );

  app.get(
    "/vendors/me/coupons",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendor.listMyCoupons(user.id);
    },
  );

  app.post(
    "/vendors/me/coupons",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorCouponCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.createMyCoupon
      >[1];
      return services.vendor.createMyCoupon(user.id, body);
    },
  );

  app.get(
    "/vendors/me/products",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return services.vendorCatalog.listProducts(user.id);
    },
  );

  app.post(
    "/vendors/me/products",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(vendorProductCreateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendorCatalog.createProduct
      >[1];
      return services.vendorCatalog.createProduct(user.id, body);
    },
  );

  app.patch(
    "/vendors/me/products/:productId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
        validateBody(vendorProductUpdateBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const body = request.body as Parameters<
        typeof services.vendorCatalog.updateProduct
      >[2];
      return services.vendorCatalog.updateProduct(user.id, productId, body);
    },
  );

  app.patch(
    "/vendors/me/products/:productId/availability",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
        validateBody(vendorProductAvailabilityBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const body = request.body as { isAvailable: boolean };
      return services.vendorCatalog.updateAvailability(
        user.id,
        productId,
        body.isAvailable,
      );
    },
  );

  app.patch(
    "/vendors/me/products/:productId/inventory",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
        validateBody(vendorProductInventoryBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const body = request.body as Parameters<
        typeof services.vendorCatalog.updateInventory
      >[2];
      return services.vendorCatalog.updateInventory(user.id, productId, body);
    },
  );

  app.delete(
    "/vendors/me/products/:productId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(vendorProductParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      return services.vendorCatalog.deleteProduct(user.id, productId);
    },
  );

  app.get(
    "/vendors/me/orders",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateQuery(vendorOrdersListQuerySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as {
        status: "pending" | "active" | "completed" | "all";
        limit: number;
      };
      return {
        data: await services.order.listOrdersForVendor(
          user.id,
          query.status,
          query.limit,
        ),
      };
    },
  );

  app.get(
    "/vendors/me/orders/:orderId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(orderIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { orderId } = request.params as { orderId: string };
      return services.order.getOrder(user.id, orderId, {
        vendorId: vendor.id,
      });
    },
  );

  app.patch(
    "/vendors/me/orders/:orderId/rider",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(orderIdParamsSchema),
        validateBody(vendorRiderBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { riderName: string; riderPhone: string };
      return services.order.assignRider(
        vendor.id,
        orderId,
        user.id,
        body.riderName,
        body.riderPhone,
      );
    },
  );

  app.post(
    "/vendors",
    { preHandler: [authenticate, validateBody(createVendorBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.vendor.createVendor
      >[1];
      return services.vendor.createVendor(user.id, body);
    },
  );

  app.patch(
    "/me",
    { preHandler: [authenticate, validateBody(profileUpdateBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.profile.updateProfile
      >[1];
      return services.profile.updateProfile(user.id, body);
    },
  );

  app.get("/me/addresses", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return { data: await services.profile.listAddresses(user.id) };
  });

  app.post(
    "/me/addresses",
    { preHandler: [authenticate, validateBody(addressBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.profile.createAddress
      >[1];
      return services.profile.createAddress(user.id, body);
    },
  );

  app.patch(
    "/me/addresses/:addressId",
    {
      preHandler: [
        authenticate,
        validateParams(addressIdParamsSchema),
        validateBody(addressBodySchema.partial()),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { addressId } = request.params as { addressId: string };
      const body = request.body as Parameters<
        typeof services.profile.updateAddress
      >[2];
      return services.profile.updateAddress(user.id, addressId, body);
    },
  );

  app.delete(
    "/me/addresses/:addressId",
    {
      preHandler: [authenticate, validateParams(addressIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { addressId } = request.params as { addressId: string };
      return services.profile.deleteAddress(user.id, addressId);
    },
  );

  app.get("/me/favorites", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    return { data: await services.profile.listFavorites(user.id) };
  });

  app.post(
    "/me/favorites/:vendorId",
    { preHandler: [authenticate, validateParams(vendorIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId } = request.params as { vendorId: string };
      return services.profile.addFavorite(user.id, vendorId);
    },
  );

  app.delete(
    "/me/favorites/:vendorId",
    { preHandler: [authenticate, validateParams(vendorIdParamsSchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId } = request.params as { vendorId: string };
      return services.profile.removeFavorite(user.id, vendorId);
    },
  );

  app.get(
    "/discovery",
    {
      preHandler: [optionalAuthenticate, validateQuery(discoveryQuerySchema)],
    },
    async (request) => {
      const query = request.query as Parameters<
        typeof services.discovery.discover
      >[0];
      const user = (request as AuthenticatedRequest).user;
      return services.discovery.discover({
        ...query,
        userId: user?.id,
      });
    },
  );

  app.get(
    "/categories",
    { preHandler: validateQuery(categoriesQuerySchema) },
    async (request) => {
      const query = request.query as { vendorKind?: "SHOP" | "SERVICE_PROVIDER" };
      return { data: await services.discovery.listCategories(query.vendorKind) };
    },
  );

  app.get(
    "/vendors/:vendorId",
    { preHandler: validateParams(vendorIdParamsSchema) },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as { lat?: string; lng?: string };
      return services.discovery.getVendor(
        vendorId,
        query.lat ? Number(query.lat) : undefined,
        query.lng ? Number(query.lng) : undefined,
      );
    },
  );

  app.get(
    "/vendors/by-code/:nazdikwalaId",
    { preHandler: validateParams(nazdikwalaIdParamsSchema) },
    async (request) => {
      const { nazdikwalaId } = request.params as { nazdikwalaId: string };
      const query = request.query as { lat?: string; lng?: string };
      return services.discovery.getVendorByCode(
        nazdikwalaId,
        query.lat ? Number(query.lat) : undefined,
        query.lng ? Number(query.lng) : undefined,
      );
    },
  );

  app.get(
    "/vendors/:vendorId/storefront",
    { preHandler: validateParams(vendorIdParamsSchema) },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as { lat?: string; lng?: string };
      return services.catalog.getStorefront(
        vendorId,
        query.lat ? Number(query.lat) : undefined,
        query.lng ? Number(query.lng) : undefined,
      );
    },
  );

  app.get(
    "/vendors/:vendorId/catalogue",
    {
      preHandler: [
        validateParams(vendorIdParamsSchema),
        validateQuery(vendorCatalogueQuerySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as {
        limit: number;
        cursor?: string;
        sectionId?: string;
      };
      return services.catalog.getCatalogue(vendorId, query);
    },
  );

  app.get(
    "/vendors/:vendorId/services",
    {
      preHandler: [
        validateParams(vendorIdParamsSchema),
        validateQuery(vendorServicesQuerySchema),
      ],
    },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      const query = request.query as {
        limit: number;
        cursor?: string;
        sectionId?: string;
      };
      return services.catalog.getVendorServices(vendorId, query);
    },
  );

  app.get(
    "/vendors/:vendorId/products",
    { preHandler: validateParams(vendorIdParamsSchema) },
    async (request) => {
      const { vendorId } = request.params as { vendorId: string };
      return { data: await services.discovery.getVendorProducts(vendorId) };
    },
  );

  app.get(
    "/products/:productId",
    { preHandler: validateParams(productIdParamsSchema) },
    async (request) => {
      const { productId } = request.params as { productId: string };
      return services.product.getProduct(productId);
    },
  );

  app.post(
    "/products/:productId/restock-requests",
    {
      preHandler: [authenticate, validateParams(productIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { productId } = request.params as { productId: string };
      const product = await repos.product.findById(productId);
      if (!product) throw notFound("Product not found");

      await app.db!.insert(app.schema!.restockRequests).values({
        userId: user.id,
        vendorId: product.vendorId,
        productId,
      });

      return { success: true };
    },
  );

  app.get(
    "/search",
    { preHandler: validateQuery(searchQuerySchema) },
    async (request) => {
      const query = request.query as {
        q: string;
        limit: number;
        lat?: number;
        lng?: number;
      };
      return {
        data: await services.discovery.search(
          query.q,
          query.limit,
          query.lat,
          query.lng,
        ),
      };
    },
  );

  app.get("/cart", { preHandler: authenticate }, async (request) => {
    const user = (request as AuthenticatedRequest).user;
    const cart = await services.cart.getCart(user.id);
    return cart ?? { items: [], subtotalMinor: 0, itemCount: 0 };
  });

  app.put(
    "/cart",
    { preHandler: [authenticate, validateBody(cartPutBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        vendorId: string;
        items: Array<{ productId: string; quantity: number }>;
      };
      return services.cart.replaceCart(user.id, body.vendorId, body.items);
    },
  );

  app.get(
    "/orders",
    {
      preHandler: [authenticate, validateQuery(ordersListQuerySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const query = request.query as {
        status: "active" | "past" | "all";
        limit: number;
      };
      return {
        data: await services.order.listOrders(
          user.id,
          query.status,
          query.limit,
        ),
      };
    },
  );

  app.post(
    "/orders",
    { preHandler: [authenticate, validateBody(createOrderBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.order.createOrder
      >[1];
      const idempotencyKey = request.headers["idempotency-key"] as
        | string
        | undefined;
      return services.order.createOrder(user.id, body, idempotencyKey);
    },
  );

  app.get(
    "/orders/:orderId",
    {
      preHandler: [authenticate, validateParams(orderIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      return services.order.getOrder(user.id, orderId);
    },
  );

  app.post(
    "/orders/:orderId/cancel",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(orderCancelBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { reason?: string };
      return services.order.cancelOrder(user.id, orderId, body.reason);
    },
  );

  app.post(
    "/orders/:orderId/payment-confirmations",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(paymentConfirmationBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as {
        role: "customer" | "vendor";
        vendorId?: string;
        screenshotAssetId?: string | null;
        outcome?: "received" | "denied";
        reason?: string;
      };

      if (body.role === "vendor" && body.outcome === "denied") {
        if (!body.vendorId) {
          throw badRequest("vendorId is required when denying payment");
        }
        return services.order.denyPayment(
          user.id,
          orderId,
          body.vendorId,
          body.reason,
        );
      }

      return services.order.confirmPayment(
        user.id,
        orderId,
        body.role,
        body.vendorId,
        body.screenshotAssetId,
      );
    },
  );

  app.post(
    "/media/upload-intents",
    {
      preHandler: [authenticate, validateBody(mediaUploadIntentBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        purpose:
          | "payment_screenshot"
          | "product_image"
          | "profile_image"
          | "vendor_banner"
          | "generic";
        contentType: string;
        byteSize?: number;
      };
      return services.media.createUploadIntent(user.id, body);
    },
  );

  app.put(
    "/media/:assetId/content",
    {
      preHandler: [authenticate, validateParams(mediaAssetParamsSchema)],
    },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      const { assetId } = request.params as { assetId: string };
      const contentType = request.headers["content-type"];
      const raw = request.body;
      let buffer: Buffer;
      if (Buffer.isBuffer(raw)) {
        buffer = raw;
      } else if (typeof raw === "string") {
        buffer = Buffer.from(raw);
      } else if (raw instanceof Uint8Array) {
        buffer = Buffer.from(raw);
      } else {
        throw badRequest("Expected raw binary upload body");
      }
      const asset = await services.media.uploadContent(
        user.id,
        assetId,
        buffer,
        typeof contentType === "string" ? contentType.split(";")[0]?.trim() : undefined,
      );
      return reply.send(asset);
    },
  );

  app.get(
    "/media/:assetId",
    {
      preHandler: [authenticate, validateParams(mediaAssetParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { assetId } = request.params as { assetId: string };
      const vendorId =
        typeof request.query === "object" &&
        request.query &&
        "vendorId" in request.query
          ? String((request.query as { vendorId?: string }).vendorId ?? "")
          : undefined;
      return services.media.getAsset(
        user.id,
        assetId,
        vendorId ? { vendorId } : undefined,
      );
    },
  );

  app.get(
    "/media/:assetId/content",
    {
      preHandler: [authenticate, validateParams(mediaAssetParamsSchema)],
    },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      const { assetId } = request.params as { assetId: string };
      const vendorId =
        typeof request.query === "object" &&
        request.query &&
        "vendorId" in request.query
          ? String((request.query as { vendorId?: string }).vendorId ?? "") ||
            undefined
          : undefined;
      const content = await services.media.readContent(
        user.id,
        assetId,
        vendorId,
      );
      return reply
        .header("Content-Type", content.mimeType)
        .send(content.bytes);
    },
  );

  app.get(
    "/vendors/:vendorId/orders/:orderId",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      return services.order.getOrder(user.id, orderId, { vendorId });
    },
  );

  app.post(
    "/vendors/:vendorId/orders/:orderId/accept",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      return services.order.acceptOrder(vendorId, orderId, user.id);
    },
  );

  app.post(
    "/vendors/:vendorId/orders/:orderId/reject",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
        validateBody(orderRejectBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      const body = request.body as { reason?: string };
      return services.order.rejectOrder(
        vendorId,
        orderId,
        body.reason,
        user.id,
      );
    },
  );

  app.post(
    "/vendors/:vendorId/orders/:orderId/status",
    {
      preHandler: [
        authenticate,
        validateParams(vendorOrderParamsSchema),
        requireVendorOwnership,
        validateBody(orderStatusBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { vendorId, orderId } = request.params as {
        vendorId: string;
        orderId: string;
      };
      const body = request.body as {
        toStatus: "PACKING" | "OUT_FOR_DELIVERY" | "DELIVERED" | "COMPLETED";
      };
      return services.order.updateOrderStatus(
        vendorId,
        orderId,
        body.toStatus,
        user.id,
      );
    },
  );

  app.post(
    "/orders/:orderId/reviews",
    {
      preHandler: [
        authenticate,
        validateParams(orderIdParamsSchema),
        validateBody(reviewBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { orderId } = request.params as { orderId: string };
      const body = request.body as { rating: number; comment?: string };
      return services.order.createReview(
        user.id,
        orderId,
        body.rating,
        body.comment,
      );
    },
  );

  app.post(
    "/coupons/validate",
    { preHandler: [authenticate, validateBody(couponValidateBodySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as {
        code: string;
        vendorId: string;
        subtotalMinor: number;
        paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
      };
      return services.coupon.validate({
        userId: user.id,
        ...body,
      });
    },
  );

  app.post(
    "/payments/razorpay/orders",
    {
      preHandler: [authenticate, validateBody(paymentOrderBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { orderId: string };
      return services.payment.createRazorpayOrder(user.id, body.orderId);
    },
  );

  app.post(
    "/payments/direct-upi/instructions",
    {
      preHandler: [authenticate, validateBody(paymentOrderBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { orderId: string };
      return services.payment.getDirectUpiInstructions(user.id, body.orderId);
    },
  );

  app.get(
    "/conversations",
    { preHandler: [authenticate] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.messaging.listForCustomer(user.id) };
    },
  );

  app.get(
    "/conversations/events",
    { preHandler: [authenticate] },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      openSseStream(request, reply, {
        onSubscribe: (send) =>
          messagingHub.subscribeCustomer(user.id, send),
        onConnect: () => presenceHub.connectCustomer(user.id),
      });
    },
  );

  app.post(
    "/conversations",
    {
      preHandler: [authenticate, validateBody(createConversationBodySchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as { vendorId?: string; orderId?: string };
      return services.messaging.getOrCreateConversation(user.id, body);
    },
  );

  app.get(
    "/conversations/:conversationId",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.getConversationForCustomer(
        user.id,
        conversationId,
      );
    },
  );

  app.get(
    "/conversations/:conversationId/messages",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return {
        data: await services.messaging.listMessagesAsCustomer(
          user.id,
          conversationId,
        ),
      };
    },
  );

  app.post(
    "/conversations/:conversationId/messages",
    {
      preHandler: [
        authenticate,
        validateParams(conversationIdParamsSchema),
        validateBody(sendMessageBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      const body = request.body as { body: string };
      return services.messaging.sendMessageAsCustomer(
        user.id,
        conversationId,
        body.body,
      );
    },
  );

  app.post(
    "/conversations/:conversationId/read",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.markReadAsCustomer(user.id, conversationId);
    },
  );

  app.get(
    "/conversations/:conversationId/events",
    {
      preHandler: [authenticate, validateParams(conversationIdParamsSchema)],
    },
    async (request, reply) => {
      const user = (request as AuthenticatedRequest).user;
      const { conversationId } = request.params as { conversationId: string };
      await services.messaging.getConversationForCustomer(
        user.id,
        conversationId,
      );
      openSseStream(request, reply, {
        onSubscribe: (send) =>
          messagingHub.subscribeConversation(conversationId, send),
        onConnect: () => presenceHub.connectCustomer(user.id),
      });
    },
  );

  app.get(
    "/vendors/me/conversations",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      return { data: await services.messaging.listForVendor(vendor.id) };
    },
  );

  app.get(
    "/vendors/me/conversations/events",
    { preHandler: [authenticate, requireVendor] },
    async (request, reply) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      openSseStream(request, reply, {
        onSubscribe: (send) => messagingHub.subscribeVendor(vendor.id, send),
        onConnect: () => presenceHub.connectVendor(vendor.id),
      });
    },
  );

  app.get(
    "/vendors/me/conversations/:conversationId",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.getConversationForVendor(
        vendor.id,
        conversationId,
      );
    },
  );

  app.get(
    "/vendors/me/conversations/:conversationId/messages",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return {
        data: await services.messaging.listMessagesAsVendor(
          vendor.id,
          conversationId,
        ),
      };
    },
  );

  app.post(
    "/vendors/me/conversations/:conversationId/messages",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
        validateBody(sendMessageBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      const body = request.body as { body: string };
      return services.messaging.sendMessageAsVendor(
        user.id,
        vendor.id,
        conversationId,
        body.body,
      );
    },
  );

  app.post(
    "/vendors/me/conversations/:conversationId/read",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      return services.messaging.markReadAsVendor(vendor.id, conversationId);
    },
  );

  app.get(
    "/vendors/me/conversations/:conversationId/events",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateParams(conversationIdParamsSchema),
      ],
    },
    async (request, reply) => {
      const vendor = (request as VendorAuthenticatedRequest).vendor;
      const { conversationId } = request.params as { conversationId: string };
      await services.messaging.getConversationForVendor(
        vendor.id,
        conversationId,
      );
      openSseStream(request, reply, {
        onSubscribe: (send) =>
          messagingHub.subscribeConversation(conversationId, send),
        onConnect: () => presenceHub.connectVendor(vendor.id),
      });
    },
  );

  app.get(
    "/notifications",
    { preHandler: [authenticate, validateQuery(paginationQuerySchema)] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.notification.list(user.id) };
    },
  );

  app.post(
    "/notifications/:notificationId/read",
    {
      preHandler: [
        authenticate,
        validateParams(notificationIdParamsSchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { notificationId } = request.params as { notificationId: string };
      return services.notification.markRead(user.id, notificationId);
    },
  );

  app.get("/jobs", async (request) => {
    const query = jobsListQuerySchema.parse(request.query ?? {});
    const data = await services.verticals.listJobs({
      lat: query.lat,
      lng: query.lng,
      radiusMeters: query.radiusMeters,
      limit: query.limit,
    });
    return { data };
  });

  app.post(
    "/jobs/:jobId/applications",
    {
      preHandler: [
        authenticate,
        validateParams(jobIdParamsSchema),
        validateBody(jobApplicationBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const { jobId } = request.params as { jobId: string };
      const body = request.body as { message?: string };
      return services.verticals.applyToJob(user.id, jobId, body);
    },
  );

  app.post(
    "/table-bookings",
    {
      preHandler: [
        authenticate,
        validateBody(createTableBookingBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.verticals.createTableBooking
      >[1];
      return services.verticals.createTableBooking(user.id, body);
    },
  );

  app.get(
    "/table-bookings",
    { preHandler: authenticate },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return {
        data: await services.verticals.listCustomerTableBookings(user.id),
      };
    },
  );

  app.get(
    "/vendors/me/jobs",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return { data: await services.verticals.listVendorJobs(user.id) };
    },
  );

  app.post(
    "/vendors/me/jobs",
    {
      preHandler: [
        authenticate,
        requireVendor,
        validateBody(createJobBodySchema),
      ],
    },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      const body = request.body as Parameters<
        typeof services.verticals.createJob
      >[1];
      return services.verticals.createJob(user.id, body);
    },
  );

  app.get(
    "/vendors/me/table-bookings",
    { preHandler: [authenticate, requireVendor] },
    async (request) => {
      const user = (request as AuthenticatedRequest).user;
      return {
        data: await services.verticals.listVendorTableBookings(user.id),
      };
    },
  );

  app.get("/services", async () => {
    const servicesList = await repos.services.listAvailable();
    return {
      data: servicesList.map((service) => ({
        id: service.id,
        vendorId: service.vendorId,
        name: service.name,
        description: service.description,
        priceMinor: Math.round(Number(service.price) * 100),
        durationMinutes: service.durationMinutes,
        imageUrl: service.imageUrl,
      })),
    };
  });

  if (app.config.apiEnv !== "production") {
    app.post("/dev/relocate-vendors", async (request) => {
      const body = request.body as { lat?: number; lng?: number };
      const lat = Number(body.lat);
      const lng = Number(body.lng);
      if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
        throw badRequest("lat and lng are required");
      }

      const { vendorsUpdated, jobsUpdated } = await relocateSeedData(
        app.db!,
        lat,
        lng,
      );
      return {
        success: true,
        updated: vendorsUpdated,
        vendorsUpdated,
        jobsUpdated,
        lat,
        lng,
      };
    });
  }
}
