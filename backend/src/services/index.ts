import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { AuthService } from "./auth.service.js";
import { CouponService, NotificationService, OrderService, PaymentService } from "./order.service.js";
import { CatalogService } from "./catalog.service.js";
import { DiscoveryService } from "./discovery.service.js";
import { MediaService } from "./media.service.js";
import { VendorCatalogService } from "./vendor-catalog.service.js";
import { VendorService } from "./vendor.service.js";
import { MessagingService } from "./messaging.service.js";
import { VerticalsService } from "./verticals.service.js";
import {
  CartService,
  ProductService,
  ProfileService,
} from "./profile.service.js";

export function createServices(repos: Repositories, config: Env) {
  const auth = new AuthService(repos, config);
  const discovery = new DiscoveryService(repos);
  const catalog = new CatalogService(repos);
  const profile = new ProfileService(repos);
  const product = new ProductService(repos);
  const cart = new CartService(repos);
  const order = new OrderService(repos, config);
  const coupon = new CouponService(repos);
  const payment = new PaymentService(repos, config);
  const notification = new NotificationService(repos);
  const media = new MediaService(repos, config);
  const vendor = new VendorService(repos, config);
  const vendorCatalog = new VendorCatalogService(repos);
  const messaging = new MessagingService(repos);
  const verticals = new VerticalsService(repos);

  return {
    auth,
    discovery,
    catalog,
    profile,
    product,
    cart,
    order,
    coupon,
    payment,
    notification,
    media,
    vendor,
    vendorCatalog,
    messaging,
    verticals,
  };
}

export type Services = ReturnType<typeof createServices>;
