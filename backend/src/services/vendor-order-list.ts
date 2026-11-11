import { orderNeedsPreparationFromLines } from "../domain/order-state-machine.js";
import type { Repositories } from "../repositories/index.js";
import {
  serializeShopCustomerDistance,
  serializeVendorOrderListItem,
} from "../utils/serializers.js";

type VendorRow = NonNullable<
  Awaited<ReturnType<Repositories["vendor"]["findById"]>>
>;
type OrderRow = Awaited<ReturnType<Repositories["order"]["listForVendor"]>>[number];

export async function serializeVendorOrdersForList(
  repos: Repositories,
  vendor: VendorRow,
  orders: OrderRow[],
) {
  if (orders.length === 0) return [];

  const orderIds = orders.map((order) => order.id);
  const userIds = [...new Set(orders.map((order) => order.userId))];
  const addressIds = [
    ...new Set(
      orders
        .map((order) => order.customerAddressId)
        .filter((id): id is string => Boolean(id)),
    ),
  ];

  const [itemRows, customers, addresses] = await Promise.all([
    repos.order.listItemsForOrderIds(orderIds),
    repos.user.getByIds(userIds),
    repos.user.getAddressesByIds(addressIds),
  ]);

  const itemsByOrderId = new Map<string, typeof itemRows>();
  for (const item of itemRows) {
    const list = itemsByOrderId.get(item.orderId) ?? [];
    list.push(item);
    itemsByOrderId.set(item.orderId, list);
  }
  const customerById = new Map(customers.map((customer) => [customer.id, customer]));
  const addressById = new Map(addresses.map((address) => [address.id, address]));

  return orders.map((order) => {
    const address = order.customerAddressId
      ? addressById.get(order.customerAddressId)
      : undefined;
    const distance = serializeShopCustomerDistance(vendor, address);
    const lineItems = itemsByOrderId.get(order.id) ?? [];
    const needsPreparation = orderNeedsPreparationFromLines(
      lineItems.map((item) => ({
        requiresPreparation: item.requiresPreparation,
      })),
    );
    return serializeVendorOrderListItem(
      order,
      customerById.get(order.userId),
      lineItems,
      {
        distance: distance?.distance ?? null,
        distanceMeters: distance?.distanceMeters ?? null,
        needsPreparation,
      },
    );
  });
}
