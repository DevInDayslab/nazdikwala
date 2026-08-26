import type { Repositories } from "../repositories/index.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import {
  badRequest,
  conflict,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { fromMinorUnits } from "../utils/money.js";

function serializeJob(job: {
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
}) {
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
    isBoosted: job.isBoosted,
    status: job.status,
    expiresAt: job.expiresAt?.toISOString() ?? null,
    createdAt: job.createdAt.toISOString(),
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
  constructor(private readonly repos: Repositories) {}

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

    return filtered.map((job) => serializeJob(job));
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
}
