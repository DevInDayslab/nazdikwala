import { messagingHub } from "./messaging-hub.js";

type SubjectType = "CUSTOMER" | "VENDOR";

/**
 * Tracks active app connections (SSE) for chat presence.
 */
class PresenceHub {
  private readonly customerConnections = new Map<string, number>();
  private readonly vendorConnections = new Map<string, number>();

  connectCustomer(userId: string) {
    return this.connect(this.customerConnections, "CUSTOMER", userId);
  }

  connectVendor(vendorId: string) {
    return this.connect(this.vendorConnections, "VENDOR", vendorId);
  }

  isCustomerOnline(userId: string) {
    return (this.customerConnections.get(userId) ?? 0) > 0;
  }

  isVendorOnline(vendorId: string) {
    return (this.vendorConnections.get(vendorId) ?? 0) > 0;
  }

  private connect(
    map: Map<string, number>,
    subjectType: SubjectType,
    subjectId: string,
  ) {
    const previous = map.get(subjectId) ?? 0;
    map.set(subjectId, previous + 1);
    if (previous === 0) {
      messagingHub.publishPresence({ subjectType, subjectId, isOnline: true });
    }

    return () => {
      const current = map.get(subjectId) ?? 0;
      if (current <= 1) {
        map.delete(subjectId);
        messagingHub.publishPresence({ subjectType, subjectId, isOnline: false });
        return;
      }
      map.set(subjectId, current - 1);
    };
  }
}

export const presenceHub = new PresenceHub();
