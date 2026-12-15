import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import type { Env } from "../config/env.js";
import type * as schema from "../db/schema/index.js";
import { BillingBabaIntegrationService } from "../integrations/billing-baba-integration.service.js";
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
import { FeedService } from "./feed.service.js";
import { EventTicketService } from "./event-ticket.service.js";
import { DeliveryService } from "./delivery.service.js";
import { WalletService } from "./wallet.service.js";
import { SubscriptionService } from "./subscription.service.js";
import { BillingBabaService } from "./billing-baba-integration.service.js";
import { IntegrationReconcileService } from "./integration-reconcile.service.js";
import { IntegrationEventIngestService } from "./integration-event-ingest.service.js";
import { IntegrationOutboxService } from "./integration-outbox.service.js";
import { IntegrationAvailabilityService } from "./integration-availability.service.js";
import { IntegrationPricingService } from "./integration-pricing.service.js";
import { IntegrationMaintenanceService } from "./integration-maintenance.service.js";
import { IntegrationOrderBridgeService } from "./integration-order-bridge.service.js";
import {
  DeviceService,
  MasterCatalogService,
  ReportService,
  VisualSearchService,
} from "./platform.service.js";

import { PostService } from "./post.service.js";
import { StoryService } from "./story.service.js";
import { ListingService } from "./listing.service.js";
import { P2pChatService } from "./p2p-chat.service.js";
import { SafetyService } from "./safety.service.js";

export function createServices(
  repos: Repositories,
  config: Env,
  db?: PostgresJsDatabase<typeof schema>,
) {
  const subscription = new SubscriptionService(repos, config);
  const auth = new AuthService(repos, config, subscription);
  const discovery = new DiscoveryService(repos, subscription);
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
  const ads = new AdsService(repos, wallet);
  const feed = new FeedService(repos, subscription, ads);
  const payment = new PaymentService(repos, config, { wallet, subscription });
  const billingBaba = new BillingBabaService(repos, config);
  const integrationReconcile = new IntegrationReconcileService(
    repos,
    config,
    billingBaba,
  );
  const integrationOutbox = new IntegrationOutboxService(
    repos,
    config,
    billingBaba,
  );
  const integrationEventIngest = new IntegrationEventIngestService(repos);
  const integrationAvailability = new IntegrationAvailabilityService(repos);
  const integrationPricing = new IntegrationPricingService(repos, config);
  integrationReconcile.setPricingService(integrationPricing);
  const integrationOrderBridge = new IntegrationOrderBridgeService(
    repos,
    integrationOutbox,
  );
  const integrationMaintenance = new IntegrationMaintenanceService(
    repos,
    config,
    integrationReconcile,
    integrationPricing,
    integrationOrderBridge,
  );
  const order = new OrderService(repos, config, {
    notify: notificationDispatch,
    whatsapp,
    payment,
    integrationOrder: integrationOrderBridge,
  });
  const coupon = new CouponService(repos);
  const notification = new NotificationService(repos);
  const media = new MediaService(repos, config);
  const vendor = new VendorService(repos, config);
  const vendorCatalog = new VendorCatalogService(repos, notificationDispatch);
  const listing = new ListingService(repos);
  const p2pChat = new P2pChatService(repos, listing, notificationDispatch);
  const safety = new SafetyService(repos);
  const messaging = new MessagingService(repos, notificationDispatch, p2pChat);
  const verticals = new VerticalsService(repos, notificationDispatch, ads);
  const admin = new AdminService(repos, config, notificationDispatch, media);
  const orderScheduler = new OrderSchedulerService(repos, notificationDispatch);
  const device = new DeviceService(repos);
  const report = new ReportService(repos);
  const story = new StoryService(repos);
  const post = new PostService(repos);
  const masterCatalog = new MasterCatalogService(repos);
  const billingBabaIntegration =
    config.integration && db && config.databaseUrl
      ? new BillingBabaIntegrationService(
          db,
          config.integration,
          config.databaseUrl,
          config.integrationCredentialsKey,
        )
      : null;
  const onBbConnected = (integrationId: string) => {
    integrationReconcile.scheduleInitialReconcile(integrationId);
  };
  billingBaba.setOnConnected(onBbConnected);
  billingBabaIntegration?.setOnConnected(onBbConnected);
  const visualSearch = new VisualSearchService(repos, config, media);
  const delivery = new DeliveryService(repos, config, notificationDispatch);
  const eventTickets = new EventTicketService(repos, config);

  return {
    auth,
    discovery,
    feed,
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
    story,
    post,
    listing,
    p2pChat,
    safety,
    ads,
    masterCatalog,
    billingBaba,
    billingBabaIntegration,
    integrationReconcile,
    integrationEventIngest,
    integrationOutbox,
    integrationAvailability,
    integrationPricing,
    integrationMaintenance,
    integrationOrderBridge,
    visualSearch,
    delivery,
    wallet,
    subscription,
    eventTickets,
  };
}

export type Services = ReturnType<typeof createServices>;
