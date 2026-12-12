import type { ImgHTMLAttributes } from "react";

type BrandLogoVariant = "mark" | "wordmark";

type BrandLogoProps = ImgHTMLAttributes<HTMLImageElement> & {
  height?: number;
  variant?: BrandLogoVariant;
};

export function BrandLogo({
  className,
  height = 40,
  variant = "mark",
  alt = "Gloxal",
  ...props
}: BrandLogoProps) {
  const wordmark = variant === "wordmark";

  return (
    <img
      {...props}
      alt={alt}
      className={className ?? "brand-logo"}
      data-variant={variant}
      height={height}
      src={wordmark ? "/gloxal-wordmark.png" : "/gloxal-logo.png"}
      width={wordmark ? undefined : height}
    />
  );
}
