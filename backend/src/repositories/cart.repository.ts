import { and, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { cartItems, carts } from "../db/schema/index.js";

export class CartRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findActiveCart(userId: string) {
    const rows = await this.db
      .select()
      .from(carts)
      .where(and(eq(carts.userId, userId), eq(carts.status, "ACTIVE")))
      .limit(1);
    return rows[0] ?? null;
  }

  async findCartItems(cartId: string) {
    return this.db
      .select()
      .from(cartItems)
      .where(eq(cartItems.cartId, cartId));
  }

  async replaceCart(
    userId: string,
    vendorId: string,
    items: Array<{ productId: string; quantity: number; unitPrice: string }>,
  ) {
    const existing = await this.findActiveCart(userId);
    if (existing && existing.vendorId !== vendorId) {
      await this.db
        .update(carts)
        .set({ status: "ABANDONED", updatedAt: new Date() })
        .where(eq(carts.id, existing.id));
    }

    let cart = existing;
    if (!cart || cart.vendorId !== vendorId) {
      const rows = await this.db
        .insert(carts)
        .values({ userId, vendorId, status: "ACTIVE" })
        .returning();
      cart = rows[0];
    } else {
      await this.db
        .delete(cartItems)
        .where(eq(cartItems.cartId, cart.id));
    }

    if (items.length > 0) {
      await this.db.insert(cartItems).values(
        items.map((item) => ({
          cartId: cart!.id,
          productId: item.productId,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
        })),
      );
    }

    await this.db
      .update(carts)
      .set({ updatedAt: new Date() })
      .where(eq(carts.id, cart!.id));

    return cart!;
  }

  async markCartConverted(cartId: string) {
    await this.db
      .update(carts)
      .set({ status: "CONVERTED", updatedAt: new Date() })
      .where(eq(carts.id, cartId));
  }

  async markActiveCartConverted(userId: string, vendorId: string) {
    const cart = await this.findActiveCart(userId);
    if (!cart || cart.vendorId !== vendorId) return;
    await this.markCartConverted(cart.id);
  }
}
