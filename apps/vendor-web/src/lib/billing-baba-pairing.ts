export type BillingBabaPairingMaterial = {
  linkChallengeId?: string;
  challengeCode?: string;
};

const V1_PREFIX = "billingbaba://pairing/v1/";
const SIX_DIGIT = /^\d{6}$/;
const UUID =
  /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;

function base64UrlDecode(token: string): string {
  const padded = token + "=".repeat((4 - (token.length % 4)) % 4);
  const binary = atob(padded.replace(/-/g, "+").replace(/_/g, "/"));
  const bytes = Uint8Array.from(binary, (c) => c.charCodeAt(0));
  return new TextDecoder().decode(bytes);
}

/**
 * Parses v5.3 structured QR (`billingbaba://pairing/v1/{base64url}`) and
 * legacy deep links; six-digit-only input for code-only pairing.
 */
export function parseBillingBabaPairingPayload(
  raw: string,
): BillingBabaPairingMaterial | null {
  const trimmed = raw.trim();
  if (!trimmed) return null;

  if (trimmed.startsWith(V1_PREFIX)) {
    const token = trimmed.slice(V1_PREFIX.length).split(/[?#]/)[0];
    if (!token) return null;
    try {
      const json = JSON.parse(base64UrlDecode(token)) as {
        c?: string;
        p?: string;
      };
      const code = json.p;
      if (code && SIX_DIGIT.test(code)) {
        return { linkChallengeId: json.c, challengeCode: code };
      }
    } catch {
      return null;
    }
  }

  try {
    const uri = new URL(trimmed);
    if (uri.protocol === "billingbaba:") {
      let id: string | undefined;
      if (UUID.test(uri.host)) id = uri.host;
      const pathId = uri.pathname
        .split("/")
        .find((segment) => UUID.test(segment));
      id ??= pathId;
      const linkMatch = /billingbaba:\/\/integration-link\/([0-9a-fA-F-]+)/.exec(
        trimmed,
      );
      id ??= linkMatch?.[1];
      const code = uri.searchParams.get("code") ?? undefined;
      if (id || code) {
        return { linkChallengeId: id, challengeCode: code };
      }
    }
  } catch {
    // not a URL
  }

  const digits = trimmed.replace(/\D/g, "");
  if (digits.length === 6) {
    return { challengeCode: digits };
  }

  return null;
}
