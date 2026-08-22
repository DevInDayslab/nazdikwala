import { and, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { productHighlights, products } from "../db/schema/index.js";

export class ProductRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findById(productId: string) {
    const rows = await this.db
      .select()
      .from(products)
      .where(eq(products.id, productId))
      .limit(1);
    return rows[0] ?? null;
  }

  async listHighlights(productId: string) {
    return this.db
      .select()
      .from(productHighlights)
      .where(eq(productHighlights.productId, productId));
  }

  async listByVendor(vendorId: string) {
    return this.db
      .select()
      .from(products)
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)));
  }
}
