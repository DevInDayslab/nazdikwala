import { and, desc, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { jobApplications, jobs, services, tableBookings } from "../db/schema/index.js";

export class JobsRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listActive(limit = 50) {
    return this.db
      .select()
      .from(jobs)
      .where(eq(jobs.status, "ACTIVE"))
      .orderBy(desc(jobs.createdAt))
      .limit(limit);
  }

  async listForVendor(vendorId: string, limit = 50) {
    return this.db
      .select()
      .from(jobs)
      .where(eq(jobs.vendorId, vendorId))
      .orderBy(desc(jobs.createdAt))
      .limit(limit);
  }

  async findById(jobId: string) {
    const rows = await this.db
      .select()
      .from(jobs)
      .where(eq(jobs.id, jobId))
      .limit(1);
    return rows[0] ?? null;
  }

  async create(input: {
    vendorId: string;
    title: string;
    description?: string | null;
    employmentType?: string | null;
    salaryMin?: string | null;
    salaryMax?: string | null;
    location?: string | null;
    latitude?: string | null;
    longitude?: string | null;
    expiresAt?: Date | null;
  }) {
    const rows = await this.db
      .insert(jobs)
      .values({
        vendorId: input.vendorId,
        title: input.title,
        description: input.description ?? null,
        employmentType: input.employmentType ?? null,
        salaryMin: input.salaryMin ?? null,
        salaryMax: input.salaryMax ?? null,
        location: input.location ?? null,
        latitude: input.latitude ?? null,
        longitude: input.longitude ?? null,
        expiresAt: input.expiresAt ?? null,
        status: "ACTIVE",
      })
      .returning();
    return rows[0]!;
  }
}

export class JobApplicationsRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findByJobAndUser(jobId: string, userId: string) {
    const rows = await this.db
      .select()
      .from(jobApplications)
      .where(
        and(
          eq(jobApplications.jobId, jobId),
          eq(jobApplications.userId, userId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async create(input: {
    jobId: string;
    userId: string;
    message?: string | null;
  }) {
    const rows = await this.db
      .insert(jobApplications)
      .values({
        jobId: input.jobId,
        userId: input.userId,
        message: input.message ?? null,
        status: "SUBMITTED",
      })
      .returning();
    return rows[0]!;
  }
}

export class TableBookingsRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: {
    vendorId: string;
    userId: string;
    bookingDate: string;
    bookingTime: string;
    guestCount: number;
    estimatedAmountMinor?: number | null;
    notes?: string | null;
  }) {
    const rows = await this.db
      .insert(tableBookings)
      .values({
        vendorId: input.vendorId,
        userId: input.userId,
        bookingDate: input.bookingDate,
        bookingTime: input.bookingTime,
        guestCount: input.guestCount,
        estimatedAmountMinor: input.estimatedAmountMinor ?? null,
        notes: input.notes ?? null,
        status: "REQUESTED",
      })
      .returning();
    return rows[0]!;
  }

  async listForVendor(vendorId: string, limit = 50) {
    return this.db
      .select()
      .from(tableBookings)
      .where(eq(tableBookings.vendorId, vendorId))
      .orderBy(desc(tableBookings.createdAt))
      .limit(limit);
  }

  async listForUser(userId: string, limit = 50) {
    return this.db
      .select()
      .from(tableBookings)
      .where(eq(tableBookings.userId, userId))
      .orderBy(desc(tableBookings.createdAt))
      .limit(limit);
  }
}

export class ServicesRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listAvailable(limit = 50) {
    return this.db
      .select()
      .from(services)
      .where(eq(services.isAvailable, true))
      .limit(limit);
  }
}
