"use client";

import { Plus, X } from "lucide-react";
import { useRef } from "react";

import { resolveMediaUrl } from "@/lib/api-client";

export const MAX_PRODUCT_PHOTOS = 5;

/** A saved photo has only a url; a newly picked one also carries its file. */
export type ProductPhoto = { url: string; file?: File };

type CatalogItemPhotoPickerProps = {
  photos: ProductPhoto[];
  onPick: (file: File | null) => void;
  onRemove: (index: number) => void;
};

export function CatalogItemPhotoPicker({
  photos,
  onPick,
  onRemove,
}: CatalogItemPhotoPickerProps) {
  const inputRef = useRef<HTMLInputElement>(null);

  return (
    <div className="catalog-item-photo-field">
      <input
        ref={inputRef}
        accept="image/*"
        className="visually-hidden"
        onChange={(event) => {
          onPick(event.target.files?.[0] ?? null);
          // Lets the same file be picked again after removing it.
          event.target.value = "";
        }}
        type="file"
      />
      {photos.map((photo, index) => (
        <span className="catalog-item-photo-tile" key={photo.url}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            alt={`Product photo ${index + 1}`}
            className="catalog-item-photo-img"
            src={photo.file ? photo.url : (resolveMediaUrl(photo.url) ?? "")}
          />
          {index === 0 ? <span className="catalog-item-photo-cover">Cover</span> : null}
          <button
            aria-label={`Remove photo ${index + 1}`}
            className="catalog-item-photo-remove"
            onClick={() => onRemove(index)}
            type="button"
          >
            <X size={14} />
          </button>
        </span>
      ))}
      {photos.length < MAX_PRODUCT_PHOTOS ? (
        <button
          aria-label="Add product photo"
          className="catalog-item-photo-tile catalog-item-photo-new"
          onClick={() => inputRef.current?.click()}
          type="button"
        >
          <Plus size={24} />
          <small>
            {photos.length}/{MAX_PRODUCT_PHOTOS}
          </small>
        </button>
      ) : null}
    </div>
  );
}
