"use client";

import { ImageIcon } from "lucide-react";
import { useState, type CSSProperties } from "react";

import { resolveMediaUrl } from "@/lib/api-client";

type MediaThumbProps = {
  imageUrl?: string | null;
  initials?: string;
  className: string;
  /** When the image is missing or fails to load, show initials or a generic icon. */
  fallback?: "initials" | "icon";
  /** Applied only to the fallback, for example a gradient behind initials. */
  fallbackStyle?: CSSProperties;
};

export function MediaThumb({
  imageUrl,
  initials,
  className,
  fallback = "initials",
  fallbackStyle,
}: MediaThumbProps) {
  const resolved = resolveMediaUrl(imageUrl);
  const [broken, setBroken] = useState(false);
  const showImage = Boolean(resolved) && !broken;

  if (showImage && resolved) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img
        alt=""
        className={className}
        onError={() => setBroken(true)}
        src={resolved}
      />
    );
  }

  if (fallback === "icon") {
    return (
      <span
        aria-hidden
        className={[className, "media-thumb-placeholder"].filter(Boolean).join(" ")}
        style={fallbackStyle}
      >
        <ImageIcon size={20} strokeWidth={1.75} />
      </span>
    );
  }

  return (
    <span
      aria-hidden
      className={[className, "initials"].filter(Boolean).join(" ")}
      style={fallbackStyle}
    >
      {initials?.trim() || "?"}
    </span>
  );
}
