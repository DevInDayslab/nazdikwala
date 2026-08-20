import type { FastifyInstance } from "fastify";
import { z } from "zod";

import { authenticate, optionalAuthenticate } from "../middleware/authenticate.js";
import { validateBody, validateParams, validateQuery } from "../middleware/validate.js";
import type { AuthenticatedRequest } from "../types/auth.js";
import { notFound } from "../utils/errors.js";
import {
  addressBodySchema,
  addressIdParamsSchema,
  cartPutBodySchema,
  categoriesQuerySchema,
  couponValidateBodySchema,
  createOrderBodySchema,
  discoveryQuerySchema,
  nazdikwalaIdParamsSchema,
  orderIdParamsSchema,
  ordersListQuerySchema,
  otpRequestBodySchema,
  otpVerifyBodySchema,
  authLoginBodySchema,
  paginationQuerySchema,
  productIdParamsSchema,
  profileUpdateBodySchema,
  refreshBodySchema,
  reviewBodySchema,
  searchQuerySchema,
  vendorCatalogueQuerySchema,
  vendorIdParamsSchema,
  vendorServicesQuerySchema,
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
      const query = request.query as { limit: number; cursor?: string };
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
      const query = request.query as { limit: number; cursor?: string };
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

  app.get("/jobs", async () => {
    const jobs = await repos.jobs.listActive();
    return {
      data: jobs.map((job) => ({
        id: job.id,
        vendorId: job.vendorId,
        title: job.title,
        description: job.description,
        employmentType: job.employmentType,
        salaryMinMinor: job.salaryMin
          ? Math.round(Number(job.salaryMin) * 100)
          : null,
        salaryMaxMinor: job.salaryMax
          ? Math.round(Number(job.salaryMax) * 100)
          : null,
        location: job.location,
        isBoosted: job.isBoosted,
        status: job.status,
      })),
    };
  });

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
}
