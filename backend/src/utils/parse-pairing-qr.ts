const PAIRING_URI =
  /^billingbaba:\/\/pairing\/v1\/([A-Za-z0-9_-]+)$/;

type PairingPayload = {
  v: number;
  c: string;
  p: string;
};

export type ParsedPairingQr = {
  linkChallengeId: string;
  challengeCode: string;
};

export function parsePairingQr(uri: string): ParsedPairingQr {
  const trimmed = uri.trim();
  const match = PAIRING_URI.exec(trimmed);
  if (!match?.[1]) {
    throw new Error("Invalid pairing QR URI");
  }
  let json: PairingPayload;
  try {
    const decoded = Buffer.from(match[1], "base64url").toString("utf8");
    json = JSON.parse(decoded) as PairingPayload;
  } catch {
    throw new Error("Invalid pairing QR payload");
  }
  if (json.v !== 1) {
    throw new Error("Unsupported pairing QR version");
  }
  if (
    typeof json.c !== "string" ||
    !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
      json.c,
    )
  ) {
    throw new Error("Invalid link challenge id in pairing QR");
  }
  if (typeof json.p !== "string" || !/^\d{6}$/.test(json.p)) {
    throw new Error("Invalid challenge code in pairing QR");
  }
  return { linkChallengeId: json.c, challengeCode: json.p };
}
