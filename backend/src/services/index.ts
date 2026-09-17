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
import { FcmService } from "./fcm.service.js";
import { WhatsAppService } from "./whatsapp.service.js";
import { NotificationDispatchService } from "./notification-dispatch.service.js";
import { AdminService } from "./admin.service.js";
import { OrderSchedulerService } from "./order-scheduler.service.js";
import { AdsService } from "./ads.service.js";
import { EventTicketService } from "./event-ticket.service.js";
import { DeliveryService } from "./delivery.service.js";
import { WalletService } from "./wallet.service.js";
import { SubscriptionService } from "./subscription.service.js";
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
  const wallet = new WalletService(repos, config);
  const subscription = new SubscriptionService(repos, config);
  const payment = new PaymentService(repos, config, { wallet, subscription });
  const order = new OrderService(repos, config, {
    notify: notificationDispatch,
    whatsapp,
    payment,
  });
  const coupon = new CouponService(repos);
  const notification = new NotificationService(repos);
  const media = new MediaService(repos, config);
  const vendor = new VendorService(repos, config, (vendorId) =>
    order.expirePendingForVendor(vendorId),
  );
  const vendorCatalog = new VendorCatalogService(repos, notificationDispatch);
  const messaging = new MessagingService(repos);
  const verticals = new VerticalsService(repos, notificationDispatch);
  const admin = new AdminService(repos, config, notificationDispatch);
  const orderScheduler = new OrderSchedulerService(repos, notificationDispatch);
  const device = new DeviceService(repos);
  const report = new ReportService(repos);
  const ads = new AdsService(repos, wallet);
  const masterCatalog = new MasterCatalogService(repos);
  const billingBaba = new BillingBabaService(repos);
  const visualSearch = new VisualSearchService(repos, config);
  const delivery = new DeliveryService(repos, config, notificationDispatch);
  const eventTickets = new EventTicketService(repos, config);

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
    orderScheduler,
    device,
    report,
    ads,
    masterCatalog,
    billingBaba,
    visualSearch,
    delivery,
    wallet,
    subscription,
    eventTickets,
  };
}

export type Services = ReturnType<typeof createServices>;
