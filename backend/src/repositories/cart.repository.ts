import { and, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { cartItems, carts } from "../db/schema/index.js";

type CartItemInput = {
  productId: string;
  quantity: number;
  unitPrice: string;
};

function collapseByProduct<T extends { productId: string; updatedAt?: Date }>(
  rows: T[],
): T[] {
  const byProduct = new Map<string, T>();
  for (const row of rows) {
    const existing = byProduct.get(row.productId);
    if (
      !existing ||
      (row.updatedAt && existing.updatedAt
        ? row.updatedAt >= existing.updatedAt
        : true)
    ) {
      byProduct.set(row.productId, row);
    }
  }
  return [...byProduct.values()];
}

function collapseReplaceItems(items: CartItemInput[]): CartItemInput[] {
  const byProduct = new Map<string, CartItemInput>();
  for (const item of items) {
    byProduct.set(item.productId, item);
  }
  return [...byProduct.values()];
}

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
    const rows = await this.db
      .select()
      .from(cartItems)
      .where(eq(cartItems.cartId, cartId));
    return collapseByProduct(rows);
  }

  async replaceCart(
    userId: string,
    vendorId: string,
    items: CartItemInput[],
  ) {
    const uniqueItems = collapseReplaceItems(items);

    return this.db.transaction(async (tx) => {
      const existingRows = await tx
        .select()
        .from(carts)
        .where(and(eq(carts.userId, userId), eq(carts.status, "ACTIVE")))
        .for("update")
        .limit(1);
      const existing = existingRows[0] ?? null;

      if (existing && existing.vendorId !== vendorId) {
        await tx
          .update(carts)
          .set({ status: "ABANDONED", updatedAt: new Date() })
          .where(eq(carts.id, existing.id));
      }

      let cart = existing;
      if (!cart || cart.vendorId !== vendorId) {
        const rows = await tx
          .insert(carts)
          .values({ userId, vendorId, status: "ACTIVE" })
          .returning();
        cart = rows[0];
      } else {
        await tx.delete(cartItems).where(eq(cartItems.cartId, cart.id));
      }

      if (uniqueItems.length > 0) {
        await tx.insert(cartItems).values(
          uniqueItems.map((item) => ({
            cartId: cart!.id,
            productId: item.productId,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
          })),
        );
      }

      await tx
        .update(carts)
        .set({ updatedAt: new Date() })
        .where(eq(carts.id, cart!.id));

      return cart!;
    });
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
