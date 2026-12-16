import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { AdminRepository } from "../repositories/admin.repository.js";
import { AuthRepository } from "../repositories/auth.repository.js";
import { CartRepository } from "../repositories/cart.repository.js";
import { CouponRepository } from "../repositories/coupon.repository.js";
import { MediaRepository } from "../repositories/media.repository.js";
import { NotificationRepository } from "../repositories/notification.repository.js";
import { MessagingRepository } from "../repositories/messaging.repository.js";
import { OrderRepository } from "../repositories/order.repository.js";
import { PaymentRepository } from "../repositories/payment.repository.js";
import { DeliveryRepository } from "../repositories/delivery.repository.js";
import { ProductRepository } from "../repositories/product.repository.js";
import { UserRepository } from "../repositories/user.repository.js";
import { VendorRepository } from "../repositories/vendor.repository.js";
import { PostRepository } from "../repositories/post.repository.js";
import { StoryRepository } from "../repositories/story.repository.js";
import { SubscriptionRepository } from "../repositories/subscription.repository.js";
import { WalletRepository } from "../repositories/wallet.repository.js";
import { CatalogRepository } from "../repositories/catalog.repository.js";
import {
  JobApplicationsRepository,
  JobsRepository,
  ServicesRepository,
  TableBookingsRepository,
} from "../repositories/verticals.repository.js";
import { IntegrationSyncRepository } from "../repositories/integration-sync.repository.js";
import { IntegrationOpsRepository } from "../repositories/integration-ops.repository.js";
import {
  AdRepository,
  DeviceRepository,
  IntegrationRepository,
  LocalEventRepository,
  MasterCatalogRepository,
  NotificationDeliveryRepository,
  ReportRepository,
  ServiceBookingRepository,
  WhatsAppEventRepository,
} from "../repositories/platform.repository.js";

import { ListingRepository } from "./listing.repository.js";

export function createRepositories(db: PostgresJsDatabase<typeof schema>) {
  return {
    admin: new AdminRepository(db),
    auth: new AuthRepository(db),
    user: new UserRepository(db),
    vendor: new VendorRepository(db),
    product: new ProductRepository(db),
    cart: new CartRepository(db),
    order: new OrderRepository(db),
    payment: new PaymentRepository(db),
    delivery: new DeliveryRepository(db),
    coupon: new CouponRepository(db),
    notification: new NotificationRepository(db),
    messaging: new MessagingRepository(db),
    catalog: new CatalogRepository(db),
    media: new MediaRepository(db),
    jobs: new JobsRepository(db),
    jobApplications: new JobApplicationsRepository(db),
    tableBookings: new TableBookingsRepository(db),
    services: new ServicesRepository(db),
    device: new DeviceRepository(db),
    report: new ReportRepository(db),
    whatsappEvent: new WhatsAppEventRepository(db),
    serviceBooking: new ServiceBookingRepository(db),
    localEvent: new LocalEventRepository(db),
    ad: new AdRepository(db),
    masterCatalog: new MasterCatalogRepository(db),
    integration: new IntegrationRepository(db),
    integrationSync: new IntegrationSyncRepository(db),
    integrationOps: new IntegrationOpsRepository(db),
    notificationDelivery: new NotificationDeliveryRepository(db),
    wallet: new WalletRepository(db),
    subscription: new SubscriptionRepository(db),
    story: new StoryRepository(db),
    post: new PostRepository(db),
    listing: new ListingRepository(db),
  };
}

export type Repositories = ReturnType<typeof createRepositories>;
