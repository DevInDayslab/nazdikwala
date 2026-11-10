/** When NW is connected, BB link-state must show a definite disconnect — not PENDING. */
export function shouldNwDisconnectForBillingBabaLinkState(peer: {
  connected: boolean;
  status?: string | null;
} | null): boolean {
  if (!peer || peer.connected) {
    return false;
  }
  const status = (peer.status ?? "").toUpperCase();
  if (status === "PENDING") {
    return false;
  }
  return true;
}
