import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { AuthService } from "./auth.service.js";
import { CouponService, OrderService, PaymentService } from "./order.service.js";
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
import { FcmService } from "./fcm.service.js";
import { WhatsAppService } from "./whatsapp.service.js";
import { NotificationDispatchService } from "./notification-dispatch.service.js";
import { AdminService } from "./admin.service.js";
import {
  AdminNotificationService,
  UserNotificationService,
} from "./admin-notification.service.js";
import { OrderSchedulerService } from "./order-scheduler.service.js";
import { AdsService } from "./ads.service.js";
import { DeliveryService } from "./delivery.service.js";
import {
  BillingBabaService,
  DeviceService,
  MasterCatalogService,
  ReportService,
  VisualSearchService,
} from "./platform.service.js";

export function createServices(repos: Repositories, config: Env) {
  const auth = new AuthService(repos, config);
  const discovery = new DiscoveryService(repos);
  const catalog = new CatalogService(repos);
  const profile = new ProfileService(repos);
  const product = new ProductService(repos);
  const cart = new CartService(repos);
  const fcm = new FcmService(config);
  const whatsapp = new WhatsAppService(repos, config);
  const notificationDispatch = new NotificationDispatchService(
    repos,
    fcm,
    whatsapp,
  );
  const payment = new PaymentService(repos, config);
  const order = new OrderService(repos, config, {
    notify: notificationDispatch,
    whatsapp,
    payment,
  });
  const coupon = new CouponService(repos);
  const notification = new UserNotificationService(repos);
  const adminNotification = new AdminNotificationService(
    repos,
    notificationDispatch,
  );
  const media = new MediaService(repos, config);
  const vendor = new VendorService(repos, config);
  const vendorCatalog = new VendorCatalogService(repos, notificationDispatch);
  const messaging = new MessagingService(repos);
  const verticals = new VerticalsService(repos, notificationDispatch);
  const admin = new AdminService(repos, config, payment);
  const orderScheduler = new OrderSchedulerService(repos, notificationDispatch);
  const device = new DeviceService(repos);
  const report = new ReportService(repos);
  const ads = new AdsService(repos);
  const masterCatalog = new MasterCatalogService(repos);
  const billingBaba = new BillingBabaService(repos);
  const visualSearch = new VisualSearchService(repos, config);
  const delivery = new DeliveryService(repos, config, notificationDispatch);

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
    fcm,
    whatsapp,
    notificationDispatch,
    admin,
    adminNotification,
    orderScheduler,
    device,
    report,
    ads,
    masterCatalog,
    billingBaba,
    visualSearch,
    delivery,
  };
}

export type Services = ReturnType<typeof createServices>;
