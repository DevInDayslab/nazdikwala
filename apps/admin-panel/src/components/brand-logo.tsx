type BrandLogoProps = {
  className?: string;
  height?: number;
};

export function BrandLogo({ className, height = 36 }: BrandLogoProps) {
  return (
    <img
      alt="Gloxal"
      className={className ?? "brand-logo"}
      height={height}
      src="/gloxal-logo.png"
      width={height}
    />
  );
}
