"use client";

import { ImageIcon, Pencil } from "lucide-react";
import { useRef } from "react";

import { resolveMediaUrl } from "@/lib/api-client";

type CatalogItemPhotoPickerProps = {
  existingImageUrl: string | null;
  previewUrl: string | null;
  onPick: (file: File | null) => void;
};

export function CatalogItemPhotoPicker({
  existingImageUrl,
  previewUrl,
  onPick,
}: CatalogItemPhotoPickerProps) {
  const inputRef = useRef<HTMLInputElement>(null);
  const resolvedExisting = resolveMediaUrl(existingImageUrl);
  const displayUrl = previewUrl ?? resolvedExisting;

  return (
    <div className="catalog-item-photo-field">
      <input
        ref={inputRef}
        accept="image/*"
        className="visually-hidden"
        onChange={(event) => onPick(event.target.files?.[0] ?? null)}
        type="file"
      />
      <button
        aria-label="Change product photo"
        className="catalog-item-photo-hit"
        onClick={() => inputRef.current?.click()}
        type="button"
      >
        <span className="catalog-item-photo-circle">
          {displayUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img alt="" className="catalog-item-photo-img" src={displayUrl} />
          ) : (
            <span
              aria-hidden
              className="catalog-item-photo-img catalog-item-photo-placeholder"
            >
              <ImageIcon size={32} strokeWidth={1.5} />
            </span>
          )}
        </span>
        <span aria-hidden className="catalog-item-photo-edit">
          <Pencil size={14} strokeWidth={2} />
        </span>
      </button>
    </div>
  );
}
