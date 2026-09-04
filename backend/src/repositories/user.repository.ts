import { eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { userAddresses, users } from "../db/schema/index.js";

export class UserRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async getById(userId: string) {
    const rows = await this.db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .limit(1);
    return rows[0] ?? null;
  }

  async updateProfile(
    userId: string,
    input: Partial<{
      name: string;
      email: string;
      gender: string;
      dateOfBirth: Date;
      orderUpdatesEnabled: boolean;
      offersEnabled: boolean;
      smsAlertsEnabled: boolean;
    }>,
  ) {
    const rows = await this.db
      .update(users)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0];
  }

  async setPremium(userId: string, isPremium: boolean) {
    const rows = await this.db
      .update(users)
      .set({ isPremium, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0] ?? null;
  }

  async listAddresses(userId: string) {
    return this.db
      .select()
      .from(userAddresses)
      .where(eq(userAddresses.userId, userId));
  }

  async getAddress(userId: string, addressId: string) {
    const rows = await this.db
      .select()
      .from(userAddresses)
      .where(
        eq(userAddresses.id, addressId),
      )
      .limit(1);
    const address = rows[0];
    if (!address || address.userId !== userId) return null;
    return address;
  }

  async createAddress(
    userId: string,
    input: {
      label: string;
      addressLine: string;
      landmark?: string;
      city: string;
      state?: string;
      postalCode: string;
      latitude?: string;
      longitude?: string;
      isDefault?: boolean;
    },
  ) {
    if (input.isDefault) {
      await this.clearDefaultAddresses(userId);
    }
    const rows = await this.db
      .insert(userAddresses)
      .values({ userId, ...input })
      .returning();
    return rows[0];
  }

  async updateAddress(
    userId: string,
    addressId: string,
    input: Partial<{
      label: string;
      addressLine: string;
      landmark: string;
      city: string;
      state: string;
      postalCode: string;
      latitude: string;
      longitude: string;
      isDefault: boolean;
    }>,
  ) {
    if (input.isDefault) {
      await this.clearDefaultAddresses(userId);
    }
    const rows = await this.db
      .update(userAddresses)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(userAddresses.id, addressId))
      .returning();
    const address = rows[0];
    if (!address || address.userId !== userId) return null;
    return address;
  }

  async deleteAddress(userId: string, addressId: string) {
    const existing = await this.getAddress(userId, addressId);
    if (!existing) return false;
    await this.db
      .delete(userAddresses)
      .where(eq(userAddresses.id, addressId));
    return true;
  }

  private async clearDefaultAddresses(userId: string) {
    const addresses = await this.listAddresses(userId);
    for (const address of addresses) {
      if (address.isDefault) {
        await this.db
          .update(userAddresses)
          .set({ isDefault: false, updatedAt: new Date() })
          .where(eq(userAddresses.id, address.id));
      }
    }
  }
}
