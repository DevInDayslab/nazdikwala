import { eq, inArray, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import { addressIdentityKey } from "../utils/address-dedupe.js";
import { conflict } from "../utils/errors.js";
import type * as schema from "../db/schema/index.js";
import {
  mediaAssets,
  orders,
  products,
  services,
  userAddresses,
  users,
  vendors,
} from "../db/schema/index.js";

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

  async getByIds(userIds: string[]) {
    if (userIds.length === 0) return [];
    return this.db.select().from(users).where(inArray(users.id, userIds));
  }

  async getAddressesByIds(addressIds: string[]) {
    if (addressIds.length === 0) return [];
    return this.db
      .select()
      .from(userAddresses)
      .where(inArray(userAddresses.id, addressIds));
  }

  async updateProfile(
    userId: string,
    input: Partial<{
      name: string;
      email: string;
      gender: string;
      dateOfBirth: Date;
      profileImageUrl: string;
      orderUpdatesEnabled: boolean;
      offersEnabled: boolean;
      smsAlertsEnabled: boolean;
    }>,
  ) {
    const rows = await this.db
      .update(users)
      .set({
        // A newly typed address is unproven until Google or Apple vouch for it.
        ...(input.email !== undefined
          ? {
              emailVerified: sql`${users.emailVerified} and lower(coalesce(${users.email}, '')) = ${input.email.trim().toLowerCase()}`,
            }
          : {}), ...input, updatedAt: new Date() })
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
    const duplicate = await this.findDuplicateAddress(userId, input);
    if (duplicate) {
      if (input.isDefault && !duplicate.isDefault) {
        await this.clearDefaultAddresses(userId);
        const updated = await this.updateAddress(userId, duplicate.id, {
          isDefault: true,
        });
        return updated ?? duplicate;
      }
      return duplicate;
    }

    if (input.isDefault) {
      await this.clearDefaultAddresses(userId);
    }
    const rows = await this.db
      .insert(userAddresses)
      .values({ userId, ...input })
      .returning();
    return rows[0];
  }

  private async findDuplicateAddress(
    userId: string,
    input: Pick<
      typeof userAddresses.$inferInsert,
      "addressLine" | "city" | "postalCode" | "landmark"
    >,
  ) {
    const key = addressIdentityKey({
      addressLine: input.addressLine,
      city: input.city,
      postalCode: input.postalCode,
      landmark: input.landmark,
    });
    const rows = await this.listAddresses(userId);
    return (
      rows.find(
        (row) =>
          addressIdentityKey({
            addressLine: row.addressLine,
            city: row.city,
            postalCode: row.postalCode,
            landmark: row.landmark,
          }) === key,
      ) ?? null
    );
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

  async deleteById(userId: string) {
    const rows = await this.db
      .delete(users)
      .where(eq(users.id, userId))
      .returning();
    return rows[0] ?? null;
  }

  /** Completes vendor account removal when the shop row is already gone. */
  async finalizeVendorUserDeletion(userId: string) {
    await this.db.transaction(async (tx) => {
      const now = new Date();
      await tx
        .update(vendors)
        .set({ ownerUserId: null, updatedAt: now })
        .where(eq(vendors.ownerUserId, userId));
      await tx.delete(mediaAssets).where(eq(mediaAssets.ownerId, userId));
      await tx.delete(users).where(eq(users.id, userId));
    });
  }

  async deleteVendorAccount(input: {
    userId: string;
    vendorId: string;
    vendorHasOrders: boolean;
  }) {
    await this.db.transaction(async (tx) => {
      const now = new Date();
      await tx
        .update(products)
        .set({
          isActive: false,
          isAvailable: false,
          updatedAt: now,
        })
        .where(eq(products.vendorId, input.vendorId));
      await tx
        .update(services)
        .set({
          isActive: false,
          isAvailable: false,
          updatedAt: now,
        })
        .where(eq(services.vendorId, input.vendorId));

      if (input.vendorHasOrders) {
        await tx
          .update(vendors)
          .set({
            ownerUserId: null,
            operationalStatus: "CLOSED",
            updatedAt: now,
          })
          .where(eq(vendors.id, input.vendorId));
      } else {
        const removedVendor = await tx
          .delete(vendors)
          .where(eq(vendors.id, input.vendorId))
          .returning({ id: vendors.id });
        if (removedVendor.length === 0) {
          await tx
            .update(vendors)
            .set({
              ownerUserId: null,
              operationalStatus: "CLOSED",
              updatedAt: now,
            })
            .where(eq(vendors.id, input.vendorId));
        }
      }

      await tx
        .update(vendors)
        .set({ ownerUserId: null, updatedAt: now })
        .where(eq(vendors.ownerUserId, input.userId));

      await tx.delete(mediaAssets).where(eq(mediaAssets.ownerId, input.userId));

      const removedUser = await tx
        .delete(users)
        .where(eq(users.id, input.userId))
        .returning({ id: users.id });
      if (removedUser.length === 0) {
        throw conflict("Account could not be deleted");
      }
    });
  }

  async deleteAddress(userId: string, addressId: string) {
    const existing = await this.getAddress(userId, addressId);
    if (!existing) return false;
    // Orders keep deliveryAddressSnapshot; drop the live pointer so saved
    // addresses can be removed after checkout.
    await this.db.transaction(async (tx) => {
      await tx
        .update(orders)
        .set({ customerAddressId: null, updatedAt: new Date() })
        .where(eq(orders.customerAddressId, addressId));
      await tx.delete(userAddresses).where(eq(userAddresses.id, addressId));
    });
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
