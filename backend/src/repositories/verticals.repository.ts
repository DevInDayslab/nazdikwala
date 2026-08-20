import { eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { jobs, services } from "../db/schema/index.js";

export class JobsRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listActive(limit = 50) {
    return this.db
      .select()
      .from(jobs)
      .where(eq(jobs.status, "ACTIVE"))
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
