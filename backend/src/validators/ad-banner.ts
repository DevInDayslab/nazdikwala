import { z } from "zod";

export const AD_BANNER_COLORS = [
  "#0F766E",
  "#C2410C",
  "#4C1D95",
  "#1E2A6E",
  "#9F1239",
  "#1D4ED8",
] as const;

const line = (max: number) => z.string().trim().max(max).optional();

export const adBannerDesignSchema = z
  .object({
    mode: z.enum(["TEMPLATE", "POSTER"]),
    templateId: z
      .enum(["spotlight", "showcase", "offer", "arch", "coupon", "word"])
      .optional(),
    color: z.string().regex(/^#[0-9A-F]{6}$/),
    line1: line(16),
    line2: line(16),
    offer: line(8),
    kicker: line(18),
    subline: line(32),
    word: line(8),
    cta: line(16),
  })
  // A poster's colour comes from its own artwork; templates use the palette.
  .refine(
    (d) =>
      d.mode === "POSTER" ||
      (d.templateId != null &&
        (AD_BANNER_COLORS as readonly string[]).includes(d.color)),
    { message: "A template needs a known layout and colour" },
  );

export type AdBannerDesign = z.infer<typeof adBannerDesignSchema>;

/** Anything customers can see changed, so an admin has to look again. */
export function adCreativeChanged(
  ad: { title: string; imageUrl: string | null; design?: unknown },
  input: { title?: string; imageUrl?: string; design?: unknown },
) {
  return (
    (input.title !== undefined && input.title.trim() !== ad.title) ||
    (input.imageUrl !== undefined && input.imageUrl !== ad.imageUrl) ||
    (input.design !== undefined &&
      JSON.stringify(input.design) !== JSON.stringify(ad.design))
  );
}
