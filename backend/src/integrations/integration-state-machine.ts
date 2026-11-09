import { IntegrationAppError } from "./integration-app-error.js";

export type VendorIntegrationStatus = "PENDING" | "CONNECTED" | "DISCONNECTED" | "ERROR";

const transitions: Record<
  VendorIntegrationStatus,
  VendorIntegrationStatus[]
> = {
  PENDING: ["CONNECTED", "ERROR", "DISCONNECTED"],
  CONNECTED: ["DISCONNECTED", "ERROR"],
  DISCONNECTED: ["CONNECTED", "PENDING", "ERROR"],
  ERROR: ["PENDING", "CONNECTED", "DISCONNECTED"],
};

export function assertTransition(
  from: VendorIntegrationStatus,
  to: VendorIntegrationStatus,
): void {
  if (!transitions[from]?.includes(to)) {
    throw new IntegrationAppError(
      "INTEGRATION_INVALID_STATE",
      `Invalid transition from ${from} to ${to}`,
      409,
    );
  }
}
