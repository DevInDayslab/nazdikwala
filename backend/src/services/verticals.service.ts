import type { Repositories } from "../repositories/index.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import type { AdsService } from "./ads.service.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import {
  badRequest,
  conflict,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { fromMinorUnits } from "../utils/money.js";
import { toPublicMediaUrl } from "../utils/media-url.js";

/** The shop behind a job, as shown on a job card and its page. */
type JobVendor = {
  id: string;
  name: string;
  locality: string | null;
  imageUrl: string | null;
  isVerified: boolean;
  ratingAverage: number;
  phone: string | null;
};

function serializeJobVendor(vendor: {
  id: string;
  name: string;
  locality: string | null;
  imageUrl: string | null;
  verificationStatus: string;
  ratingAverage: string | number;
  phone: string | null;
}): JobVendor {
  return {
    id: vendor.id,
    name: vendor.name,
    locality: vendor.locality,
    imageUrl: toPublicMediaUrl(vendor.imageUrl),
    isVerified: vendor.verificationStatus === "VERIFIED",
    ratingAverage: Number(vendor.ratingAverage),
    phone: vendor.phone,
  };
}

function serializeJob(
  job: {
    id: string;
    vendorId: string;
    title: string;
    description: string | null;
    employmentType: string | null;
    salaryMin: string | null;
    salaryMax: string | null;
    location: string | null;
    latitude: string | null;
    longitude: string | null;
    isBoosted: boolean;
    status: string;
    expiresAt: Date | null;
    createdAt: Date;
  },
  extras?: {
    vendorWhatsapp?: string | null;
    adId?: string | null;
    isBoosted?: boolean;
    vendor?: JobVendor | null;
  },
) {
  return {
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
    latitude: job.latitude ? Number(job.latitude) : null,
    longitude: job.longitude ? Number(job.longitude) : null,
    isBoosted: extras?.isBoosted ?? job.isBoosted,
    isSponsored: Boolean(extras?.adId) || extras?.isBoosted || job.isBoosted,
    adId: extras?.adId ?? null,
    status: job.status,
    expiresAt: job.expiresAt?.toISOString() ?? null,
    createdAt: job.createdAt.toISOString(),
    vendorWhatsapp: extras?.vendorWhatsapp ?? null,
    vendor: extras?.vendor ?? null,
  };
}

function serializeTableBooking(
  booking: {
    id: string;
    vendorId: string;
    userId: string;
    bookingDate: string;
    bookingTime: string;
    guestCount: number;
    status: string;
    estimatedAmountMinor: number | null;
    notes: string | null;
    createdAt: Date;
    updatedAt: Date;
  },
  extras?: { vendorName?: string; shopName?: string },
) {
  return {
    id: booking.id,
    vendorId: booking.vendorId,
    userId: booking.userId,
    bookingDate: booking.bookingDate,
    bookingTime: booking.bookingTime,
    guestCount: booking.guestCount,
    status: booking.status,
    estimatedAmountMinor: booking.estimatedAmountMinor,
    notes: booking.notes,
    vendorName: extras?.vendorName ?? extras?.shopName,
    shopName: extras?.shopName,
    createdAt: booking.createdAt.toISOString(),
    updatedAt: booking.updatedAt.toISOString(),
  };
}

export class VerticalsService {
  constructor(
    private readonly repos: Repositories,
    private readonly notify?: NotificationDispatchService,
    private readonly ads?: AdsService,
  ) {}

  private async assertVendorOwner(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    return vendor;
  }

  async listJobs(input?: {
    lat?: number;
    lng?: number;
    radiusMeters?: number;
    limit?: number;
  }) {
    const jobs = await this.repos.jobs.listActive(input?.limit ?? 50);
    const radiusMeters = input?.radiusMeters ?? 50000;
    const hasGeo =
      input?.lat !== undefined &&
      input?.lng !== undefined &&
      Number.isFinite(input.lat) &&
      Number.isFinite(input.lng);

    const filtered = hasGeo
      ? jobs.filter((job) => {
          if (!job.latitude || !job.longitude) {
            return true;
          }
          const distance = haversineDistanceMeters(
            input!.lat!,
            input!.lng!,
            Number(job.latitude),
            Number(job.longitude),
          );
          return distance <= radiusMeters;
        })
      : jobs;

    const vendorCache = new Map<
      string,
      { whatsapp: string | null; vendor: JobVendor | null }
    >();
    const result = [];
    for (const job of filtered) {
      let cached = vendorCache.get(job.vendorId);
      if (cached === undefined) {
        const vendor = await this.repos.vendor.findById(job.vendorId);
        cached = {
          whatsapp: vendor?.whatsappNumber ?? null,
          vendor: vendor ? serializeJobVendor(vendor) : null,
        };
        vendorCache.set(job.vendorId, cached);
      }
      result.push(
        serializeJob(job, {
          vendorWhatsapp: cached.whatsapp,
          vendor: cached.vendor,
        }),
      );
    }

    if (!this.ads) {
      return result;
    }

    const placements = await this.ads.getJobPlacements({
      lat: input?.lat,
      lng: input?.lng,
      limit: 3,
    });
    const boostedByJobId = new Map<string, string>();
    for (const placement of placements.data) {
      if (placement.jobId && !boostedByJobId.has(placement.jobId)) {
        boostedByJobId.set(placement.jobId, placement.id);
      }
    }
    if (boostedByJobId.size === 0) {
      return result;
    }

    const pinned = [];
    const rest = [];
    for (const item of result) {
      const adId = boostedByJobId.get(item.id);
      if (adId) {
        pinned.push({ ...item, isBoosted: true, isSponsored: true, adId });
      } else {
        rest.push(item);
      }
    }
    return [...pinned, ...rest];
  }

  /** One job with its shop, and the caller's application if there is one. */
  async getJob(jobId: string, userId?: string) {
    const job = await this.repos.jobs.findById(jobId);
    if (!job || job.status !== "ACTIVE") {
      throw notFound("Job not found");
    }
    const vendor = await this.repos.vendor.findById(job.vendorId);
    const application = userId
      ? await this.repos.jobApplications.findByJobAndUser(jobId, userId)
      : null;
    return {
      ...serializeJob(job, {
        vendorWhatsapp: vendor?.whatsappNumber ?? null,
        vendor: vendor ? serializeJobVendor(vendor) : null,
      }),
      application: application
        ? {
            id: application.id,
            status: application.status,
            appliedAt: application.createdAt.toISOString(),
          }
        : null,
    };
  }

  async listVendorJobs(userId: string) {
    const vendor = await this.assertVendorOwner(userId);
    const jobs = await this.repos.jobs.listForVendor(vendor.id);
    return jobs.map((job) => serializeJob(job));
  }

  async createJob(
    userId: string,
    body: {
      title: string;
      description?: string;
      employmentType?: string;
      salaryMinMinor?: number;
      salaryMaxMinor?: number;
      location?: string;
      expiresAt?: string;
    },
  ) {
    const vendor = await this.assertVendorOwner(userId);
    if (vendor.verificationStatus !== "VERIFIED") {
      throw unprocessable("Vendor must be verified before posting jobs");
    }

    const salaryMaxMinor = body.salaryMaxMinor ?? body.salaryMinMinor;
    if (
      salaryMaxMinor !== undefined &&
      salaryMaxMinor > 20_000 * 100
    ) {
      throw badRequest("Job salary must be under ₹20,000 per month");
    }

    const job = await this.repos.jobs.create({
      vendorId: vendor.id,
      title: body.title.trim(),
      description: body.description?.trim() ?? null,
      employmentType: body.employmentType?.trim() ?? null,
      salaryMin: body.salaryMinMinor
        ? String(fromMinorUnits(body.salaryMinMinor))
        : null,
      salaryMax: body.salaryMaxMinor
        ? String(fromMinorUnits(body.salaryMaxMinor))
        : null,
      location: body.location?.trim() ?? vendor.locality ?? null,
      latitude: vendor.latitude,
      longitude: vendor.longitude,
      expiresAt: body.expiresAt ? new Date(body.expiresAt) : null,
    });

    return serializeJob(job);
  }

  async applyToJob(
    userId: string,
    jobId: string,
    body: { message?: string },
  ) {
    const job = await this.repos.jobs.findById(jobId);
    if (!job || job.status !== "ACTIVE") {
      throw notFound("Job not found");
    }

    const existing = await this.repos.jobApplications.findByJobAndUser(
      jobId,
      userId,
    );
    if (existing) {
      throw conflict("You have already applied to this job");
    }

    const application = await this.repos.jobApplications.create({
      jobId,
      userId,
      message: body.message?.trim() ?? null,
    });

    return {
      id: application.id,
      jobId: application.jobId,
      status: application.status,
      createdAt: application.createdAt.toISOString(),
    };
  }

  async updateJobApplicationStatus(
    userId: string,
    jobId: string,
    applicationId: string,
    status: "VIEWED" | "REJECTED" | "ACCEPTED",
  ) {
    const vendor = await this.assertVendorOwner(userId);
    const job = await this.repos.jobs.findById(jobId);
    if (!job || job.vendorId !== vendor.id) {
      throw notFound("Job not found");
    }

    const application = await this.repos.jobApplications.findById(applicationId);
    if (!application || application.jobId !== jobId) {
      throw notFound("Application not found");
    }

    const updated = await this.repos.jobApplications.updateStatus(
      applicationId,
      status,
    );
    if (!updated) {
      throw notFound("Application not found");
    }

    return {
      id: updated.id,
      jobId: updated.jobId,
      status: updated.status,
      updatedAt: updated.updatedAt.toISOString(),
    };
  }

  async listJobApplications(userId: string, jobId: string) {
    const vendor = await this.assertVendorOwner(userId);
    const job = await this.repos.jobs.findById(jobId);
    if (!job || job.vendorId !== vendor.id) {
      throw notFound("Job not found");
    }

    const applications = await this.repos.jobApplications.listForJob(jobId);
    const result = [];
    for (const application of applications) {
      const applicant = await this.repos.user.getById(application.userId);
      result.push({
        id: application.id,
        jobId: application.jobId,
        userId: application.userId,
        applicantName: applicant?.name ?? null,
        applicantPhone: applicant?.phone ?? null,
        message: application.message,
        status: application.status,
        createdAt: application.createdAt.toISOString(),
      });
    }
    return result;
  }

  async createTableBooking(
    userId: string,
    body: {
      vendorId: string;
      bookingDate: string;
      bookingTime: string;
      guestCount: number;
      estimatedAmountMinor?: number;
      notes?: string;
    },
  ) {
    const vendor = await this.repos.vendor.findVerifiedById(body.vendorId);
    if (!vendor) {
      throw notFound("Shop not found");
    }
    if (!vendor.supportsBooking) {
      throw unprocessable("This shop does not accept table bookings");
    }

    const booking = await this.repos.tableBookings.create({
      vendorId: body.vendorId,
      userId,
      bookingDate: body.bookingDate,
      bookingTime: body.bookingTime.trim(),
      guestCount: body.guestCount,
      estimatedAmountMinor: body.estimatedAmountMinor ?? null,
      notes: body.notes?.trim() ?? null,
    });

    return serializeTableBooking(booking, {
      vendorName: vendor.name,
      shopName: vendor.name,
    });
  }

  async listVendorTableBookings(userId: string) {
    const vendor = await this.assertVendorOwner(userId);
    const bookings = await this.repos.tableBookings.listForVendor(vendor.id);
    return bookings.map((booking) =>
      serializeTableBooking(booking, { shopName: vendor.name }),
    );
  }

  async listCustomerTableBookings(userId: string) {
    const bookings = await this.repos.tableBookings.listForUser(userId);
    const result = [];
    for (const booking of bookings) {
      const vendor = await this.repos.vendor.findById(booking.vendorId);
      result.push(
        serializeTableBooking(booking, {
          shopName: vendor?.name,
          vendorName: vendor?.name,
        }),
      );
    }
    return result;
  }

  async updateTableBookingStatus(
    userId: string,
    bookingId: string,
    status: "CONFIRMED" | "CANCELLED" | "COMPLETED" | "NO_SHOW",
    asVendor = false,
  ) {
    const booking = asVendor
      ? await this.repos.tableBookings.findById(bookingId)
      : await this.repos.tableBookings.findById(bookingId);

    if (!booking) {
      throw notFound("Booking not found");
    }

    if (asVendor) {
      const vendor = await this.assertVendorOwner(userId);
      if (booking.vendorId !== vendor.id) {
        throw notFound("Booking not found");
      }
    } else if (booking.userId !== userId) {
      throw notFound("Booking not found");
    }

    const updated = await this.repos.tableBookings.updateStatus(
      bookingId,
      status,
    );
    if (!updated) {
      throw notFound("Booking not found");
    }

    const targetUserId = asVendor ? booking.userId : booking.userId;
    await this.notify?.notify({
      userId: targetUserId,
      type: "BOOKING",
      title: "Table booking updated",
      body: `Your table booking is now ${status.toLowerCase().replace("_", " ")}.`,
      data: { bookingId, status },
    });

    const vendor = await this.repos.vendor.findById(booking.vendorId);
    return serializeTableBooking(updated, {
      shopName: vendor?.name,
      vendorName: vendor?.name,
    });
  }

  async createServiceBooking(
    userId: string,
    body: {
      serviceId: string;
      bookingDate: string;
      bookingTime: string;
      notes?: string;
    },
  ) {
    const service = await this.repos.services.findById(body.serviceId);
    if (!service || !service.isActive) {
      throw notFound("Service not found");
    }

    const vendor = await this.repos.vendor.findVerifiedById(service.vendorId);
    if (!vendor) {
      throw notFound("Service provider not found");
    }

    const booking = await this.repos.serviceBooking.create({
      serviceId: service.id,
      vendorId: vendor.id,
      userId,
      bookingDate: body.bookingDate,
      bookingTime: body.bookingTime,
      notes: body.notes?.trim(),
    });

    await this.notify?.notify({
      userId,
      type: "BOOKING",
      title: "Service booking requested",
      body: `Your booking for ${service.name} on ${body.bookingDate} was submitted.`,
      data: { bookingId: booking.id, serviceId: service.id },
    });

    return {
      id: booking.id,
      serviceId: booking.serviceId,
      vendorId: booking.vendorId,
      bookingDate: booking.bookingDate,
      bookingTime: booking.bookingTime,
      status: booking.status,
      createdAt: booking.createdAt.toISOString(),
    };
  }

  async listCustomerServiceBookings(userId: string) {
    const bookings = await this.repos.serviceBooking.listForUser(userId);
    const result = [];
    for (const booking of bookings) {
      const service = await this.repos.services.findById(booking.serviceId);
      const vendor = await this.repos.vendor.findById(booking.vendorId);
      result.push({
        id: booking.id,
        serviceId: booking.serviceId,
        serviceName: service?.name,
        vendorId: booking.vendorId,
        vendorName: vendor?.name,
        bookingDate: booking.bookingDate,
        bookingTime: booking.bookingTime,
        status: booking.status,
        createdAt: booking.createdAt.toISOString(),
      });
    }
    return result;
  }

  async listVendorServiceBookings(userId: string) {
    const vendor = await this.assertVendorOwner(userId);
    const bookings = await this.repos.serviceBooking.listForVendor(vendor.id);
    const result = [];
    for (const booking of bookings) {
      const service = await this.repos.services.findById(booking.serviceId);
      result.push({
        id: booking.id,
        serviceId: booking.serviceId,
        serviceName: service?.name,
        userId: booking.userId,
        bookingDate: booking.bookingDate,
        bookingTime: booking.bookingTime,
        status: booking.status,
        createdAt: booking.createdAt.toISOString(),
      });
    }
    return result;
  }

  async updateServiceBookingStatus(
    userId: string,
    bookingId: string,
    status: "CONFIRMED" | "SCHEDULED" | "CANCELLED" | "COMPLETED" | "NO_SHOW",
  ) {
    const booking = await this.repos.serviceBooking.findById(bookingId);
    if (!booking) {
      throw notFound("Booking not found");
    }

    const vendor = await this.assertVendorOwner(userId);
    if (booking.vendorId !== vendor.id) {
      throw notFound("Booking not found");
    }

    if (booking.status === status) {
      return {
        id: booking.id,
        status: booking.status,
        updatedAt: booking.updatedAt.toISOString(),
      };
    }

    const allowed: Record<string, string[]> = {
      REQUESTED: ["CONFIRMED", "CANCELLED"],
      CONFIRMED: ["SCHEDULED", "CANCELLED", "COMPLETED"],
      SCHEDULED: ["COMPLETED", "CANCELLED", "NO_SHOW"],
    };
    if (!allowed[booking.status]?.includes(status)) {
      throw conflict("Invalid service booking status transition");
    }

    const updated = await this.repos.serviceBooking.updateStatus(
      bookingId,
      status,
    );
    if (!updated) {
      throw notFound("Booking not found");
    }

    await this.notify?.notify({
      userId: booking.userId,
      type: "BOOKING",
      title: "Service booking updated",
      body: `Your service booking is now ${status.toLowerCase().replace("_", " ")}.`,
      data: { bookingId, status },
    });

    return {
      id: updated.id,
      status: updated.status,
      updatedAt: updated.updatedAt.toISOString(),
    };
  }

  async cancelCustomerTableBooking(userId: string, bookingId: string) {
    const booking = await this.repos.tableBookings.findById(bookingId);
    if (!booking || booking.userId !== userId) {
      throw notFound("Booking not found");
    }
    if (booking.status !== "REQUESTED" && booking.status !== "CONFIRMED") {
      throw badRequest("This booking cannot be cancelled");
    }

    const updated = await this.repos.tableBookings.updateStatus(
      bookingId,
      "CANCELLED",
    );
    if (!updated) {
      throw notFound("Booking not found");
    }

    const vendor = await this.repos.vendor.findById(booking.vendorId);
    return serializeTableBooking(updated, {
      shopName: vendor?.name,
      vendorName: vendor?.name,
    });
  }

  async cancelCustomerServiceBooking(userId: string, bookingId: string) {
    const booking = await this.repos.serviceBooking.findById(bookingId);
    if (!booking || booking.userId !== userId) {
      throw notFound("Booking not found");
    }
    if (
      booking.status !== "REQUESTED" &&
      booking.status !== "CONFIRMED" &&
      booking.status !== "SCHEDULED"
    ) {
      throw badRequest("This booking cannot be cancelled");
    }

    const updated = await this.repos.serviceBooking.updateStatus(
      bookingId,
      "CANCELLED",
    );
    if (!updated) {
      throw notFound("Booking not found");
    }

    const service = await this.repos.services.findById(booking.serviceId);
    const vendor = await this.repos.vendor.findById(booking.vendorId);
    return {
      id: updated.id,
      serviceId: updated.serviceId,
      serviceName: service?.name,
      vendorId: updated.vendorId,
      vendorName: vendor?.name,
      bookingDate: updated.bookingDate,
      bookingTime: updated.bookingTime,
      status: updated.status,
      updatedAt: updated.updatedAt.toISOString(),
    };
  }

  async listLocalEvents(input?: { limit?: number }) {
    const events = await this.repos.localEvent.listPublished(input);
    return events.map((event) => this.serializeLocalEvent(event));
  }

  async getLocalEvent(eventId: string) {
    const event = await this.repos.localEvent.findById(eventId);
    if (!event || event.status === "DRAFT") {
      throw notFound("Event not found");
    }
    return this.serializeLocalEvent(event);
  }

  private serializeLocalEvent(event: {
    id: string;
    title: string;
    description: string | null;
    venueName: string | null;
    address: string | null;
    latitude: string | null;
    longitude: string | null;
    startsAt: Date;
    endsAt: Date | null;
    imageUrl: string | null;
    status: string;
    ticketPriceMinor?: number | null;
  }) {
    return {
      id: event.id,
      title: event.title,
      description: event.description,
      venueName: event.venueName,
      address: event.address,
      latitude: event.latitude ? Number(event.latitude) : null,
      longitude: event.longitude ? Number(event.longitude) : null,
      startsAt: event.startsAt.toISOString(),
      endsAt: event.endsAt?.toISOString() ?? null,
      imageUrl: event.imageUrl,
      status: event.status,
      ticketPriceMinor: event.ticketPriceMinor ?? 10000,
    };
  }
}
