/**
 * Live Growth & Ads end-to-end check against the running local API.
 * Mirrors the vendor-app create payload (rupees * 100, millisecond UTC dates).
 */
const BASE = process.env.API_BASE_URL ?? "http://127.0.0.1:8080";
const OTP = process.env.DEV_OTP_CODE ?? "123456";

type Json = Record<string, unknown>;

async function request(
  method: string,
  path: string,
  options?: { token?: string; body?: unknown },
) {
  const hasBody = options?.body !== undefined || method !== "GET";
  const response = await fetch(`${BASE}${path}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(options?.token ? { Authorization: `Bearer ${options.token}` } : {}),
    },
    body: hasBody ? JSON.stringify(options?.body ?? {}) : undefined,
  });
  const text = await response.text();
  let json: Json | null = null;
  try {
    json = text ? (JSON.parse(text) as Json) : null;
  } catch {
    json = { raw: text };
  }
  return { status: response.status, json };
}

function toApiDateTime(value: Date) {
  const iso = value.toISOString();
  return `${iso.slice(0, 19)}.${String(value.getUTCMilliseconds()).padStart(3, "0")}Z`;
}

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) {
    throw new Error(message);
  }
}

async function createVendor() {
  const phone = `98765${Date.now().toString().slice(-5)}`;
  const verify = await request("POST", "/v1/auth/vendor/otp/verify", {
    body: { phone, otp: OTP },
  });
  assert(verify.status === 200, `vendor otp failed ${verify.status} ${JSON.stringify(verify.json)}`);
  const accessToken = String(verify.json?.accessToken ?? "");
  assert(accessToken, "missing accessToken");

  const vendor = await request("POST", "/v1/vendors", {
    token: accessToken,
    body: {
      name: `Ads E2E Shop ${Date.now()}`,
      latitude: 23.2599,
      longitude: 77.4126,
      locality: "Arera Colony",
      vendorKind: "SHOP",
    },
  });
  assert(vendor.status === 200, `create vendor failed ${vendor.status} ${JSON.stringify(vendor.json)}`);

  const product = await request("POST", "/v1/vendors/me/products", {
    token: accessToken,
    body: {
      name: "E2E Promoted Tea",
      priceMinor: 2000,
      mrpMinor: 2500,
      isAvailable: true,
    },
  });
  assert(product.status === 200, `create product failed ${product.status} ${JSON.stringify(product.json)}`);

  return {
    accessToken,
    vendorId: String(vendor.json?.id ?? ""),
    productId: String(product.json?.id ?? ""),
    vendorName: String(vendor.json?.name ?? ""),
  };
}

async function main() {
  const health = await request("GET", "/health");
  assert(health.status === 200 && health.json?.status === "ok", `backend unhealthy ${JSON.stringify(health.json)}`);
  console.log("health ok");

  const vendor = await createVendor();
  const startsAt = toApiDateTime(new Date(Date.now() - 60_000));
  const endsAt = toApiDateTime(new Date(Date.now() + 7 * 86_400_000));

  const shopCampaign = await request("POST", "/v1/ads/campaigns", {
    token: vendor.accessToken,
    body: {
      name: "E2E Promote Shop",
      adType: "SPONSORED_VENDOR",
      budgetMinor: 500 * 100,
      dailyBudgetMinor: 200 * 100,
      bidAmountMinor: 5 * 100,
      startsAt,
      endsAt,
      submit: true,
    },
  });
  assert(
    shopCampaign.status === 200 && shopCampaign.json?.id,
    `shop campaign create failed ${shopCampaign.status} ${JSON.stringify(shopCampaign.json)}`,
  );
  assert(shopCampaign.json?.status === "ACTIVE", `shop campaign not ACTIVE: ${shopCampaign.json?.status}`);
  console.log("created shop campaign", shopCampaign.json?.id);

  const productCampaign = await request("POST", "/v1/ads/campaigns", {
    token: vendor.accessToken,
    body: {
      name: "E2E Promote Product",
      adType: "SPONSORED_PRODUCT",
      productId: vendor.productId,
      budgetMinor: 500 * 100,
      dailyBudgetMinor: 200 * 100,
      bidAmountMinor: 5 * 100,
      startsAt,
      endsAt,
      submit: true,
    },
  });
  assert(
    productCampaign.status === 200 && productCampaign.json?.id,
    `product campaign create failed ${productCampaign.status} ${JSON.stringify(productCampaign.json)}`,
  );
  console.log("created product campaign", productCampaign.json?.id);

  const list = await request("GET", "/v1/ads/campaigns", { token: vendor.accessToken });
  assert(list.status === 200, `list failed ${list.status} ${JSON.stringify(list.json)}`);
  const rows = (list.json?.data as Json[] | undefined) ?? [];
  assert(rows.length >= 2, `expected 2 campaigns, got ${rows.length}`);
  console.log("listed campaigns", rows.length);

  const shopId = String(shopCampaign.json?.id);
  const analytics = await request("GET", `/v1/ads/campaigns/${shopId}/analytics`, {
    token: vendor.accessToken,
  });
  assert(analytics.status === 200, `analytics failed ${analytics.status} ${JSON.stringify(analytics.json)}`);
  assert(analytics.json?.budgetMinor === 50000, `budget mismatch ${analytics.json?.budgetMinor}`);
  console.log("analytics", analytics.json);

  const detail = await request("GET", `/v1/ads/campaigns/${shopId}`, {
    token: vendor.accessToken,
  });
  assert(detail.status === 200, `detail failed ${detail.status} ${JSON.stringify(detail.json)}`);
  const adId = String((detail.json?.ad as Json | undefined)?.id ?? "");
  assert(adId, "missing ad id");

  const home = await request(
    "GET",
    `/v1/ads/placements/home?lat=23.2599&lng=77.4126`,
  );
  assert(home.status === 200, `home placements failed ${home.status} ${JSON.stringify(home.json)}`);
  const homeAds = (home.json?.data as Json[] | undefined) ?? [];
  assert(
    homeAds.some((item) => item.id === adId),
    `shop ad ${adId} missing from home placements ${JSON.stringify(home.json)}`,
  );
  console.log("home placements", homeAds.length);

  const search = await request(
    "GET",
    `/v1/ads/placements/search?query=E2E&lat=23.2599&lng=77.4126`,
  );
  assert(search.status === 200, `search placements failed ${search.status} ${JSON.stringify(search.json)}`);
  const searchAds = (search.json?.data as Json[] | undefined) ?? [];
  assert(searchAds.length > 0, `search placements empty ${JSON.stringify(search.json)}`);
  console.log("search placements", searchAds.length);

  const impression = await request("POST", `/v1/ads/${adId}/impression`);
  assert(impression.status === 200, `impression failed ${impression.status} ${JSON.stringify(impression.json)}`);
  const click = await request("POST", `/v1/ads/${adId}/click`);
  assert(click.status === 200, `click failed ${click.status} ${JSON.stringify(click.json)}`);

  const after = await request("GET", `/v1/ads/campaigns/${shopId}/analytics`, {
    token: vendor.accessToken,
  });
  assert(after.status === 200, `post-click analytics failed ${after.status}`);
  assert(Number(after.json?.impressions) >= 1, `impressions not recorded ${after.json?.impressions}`);
  assert(Number(after.json?.clicks) >= 1, `clicks not recorded ${after.json?.clicks}`);
  assert(Number(after.json?.spentMinor) === 500, `spend mismatch ${after.json?.spentMinor}`);
  console.log("after click", after.json);

  const pause = await request("POST", `/v1/ads/campaigns/${shopId}/pause`, {
    token: vendor.accessToken,
  });
  assert(pause.status === 200, `pause failed ${pause.status} ${JSON.stringify(pause.json)}`);
  assert(pause.json?.status === "PAUSED", `pause status ${pause.json?.status}`);

  const pausedClick = await request("POST", `/v1/ads/${adId}/click`);
  assert(pausedClick.status === 422, `click on paused campaign should 422, got ${pausedClick.status}`);

  const resume = await request("POST", `/v1/ads/campaigns/${shopId}/resume`, {
    token: vendor.accessToken,
  });
  assert(resume.status === 200, `resume failed ${resume.status} ${JSON.stringify(resume.json)}`);
  assert(resume.json?.status === "ACTIVE", `resume status ${resume.json?.status}`);
  console.log("pause/resume ok");

  await request("POST", `/v1/ads/campaigns/${shopId}/pause`, {
    token: vendor.accessToken,
  });
  await request("POST", `/v1/ads/campaigns/${String(productCampaign.json?.id)}/pause`, {
    token: vendor.accessToken,
  });

  console.log("GROWTH_ADS_E2E_OK");
}

main().catch((error) => {
  console.error("GROWTH_ADS_E2E_FAILED", error);
  process.exit(1);
});
