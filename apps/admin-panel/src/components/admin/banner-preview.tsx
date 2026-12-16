import { resolveMediaUrl } from "@/lib/api-client";

export type BannerAd = {
  adType: string;
  title: string;
  imageUrl: string | null;
  design?: { color?: string } | null;
};

/** The banner as customers meet it: under the Home header and search bar. */
export function BannerPreview({ ad }: { ad: BannerAd }) {
  const color = ad.design?.color ?? "#1A1F3D";
  return (
    <div style={{ maxWidth: 390, margin: "0 auto", borderRadius: 16, overflow: "hidden" }}>
      <div style={{ background: `color-mix(in srgb, ${color}, black 50%)`, color: "#fff", padding: "12px 16px 0" }}>
        <strong>Your area</strong>
        <div style={{ display: "flex", gap: 4, marginTop: 8 }}>
          {["Nearby Deals", "Top Rated", "Buy / Sell"].map((tab, index) => (
            <span
              key={tab}
              style={{
                flex: 1,
                textAlign: "center",
                fontSize: 11,
                fontWeight: 700,
                padding: "12px 0 8px",
                borderRadius: "12px 12px 0 0",
                background: index === 0 ? color : "rgba(255,255,255,0.08)",
              }}
            >
              {tab}
            </span>
          ))}
        </div>
      </div>
      <div style={{ background: color, padding: "9px 16px" }}>
        <div style={{ background: "#fff", color: "#888", borderRadius: 99, padding: "9px 16px", fontSize: 12 }}>
          Search products, shops, places
        </div>
      </div>
      <div style={{ position: "relative", aspectRatio: "1170 / 480", background: color }}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          alt={ad.title}
          src={resolveMediaUrl(ad.imageUrl) ?? ""}
          style={{ width: "100%", height: "100%", objectFit: "cover", display: "block" }}
        />
        <span style={{ position: "absolute", right: 8, bottom: 8, fontSize: 9, fontWeight: 700, color: "#fff", background: "rgba(0,0,0,0.45)", borderRadius: 99, padding: "2px 8px" }}>
          Sponsored
        </span>
      </div>
      {!ad.design ? (
        <p style={{ fontSize: 12, padding: 8 }}>
          Older style banner: the app darkens it and writes “{ad.title}” over it.
        </p>
      ) : null}
    </div>
  );
}
