"use client";

import { GripVertical, ImageIcon, X } from "lucide-react";
import { useRef, useState } from "react";

import { resolveMediaUrl } from "@/lib/api-client";

export type CatalogSectionCard = {
  id: string;
  name: string;
  imageUrl?: string | null;
  sortOrder?: number;
};

type CatalogSectionBoardProps = {
  sections: CatalogSectionCard[];
  onRemove: (sectionId: string) => void;
  onReorder: (sectionIds: string[]) => void;
  onImageChange: (sectionId: string, file: File) => void;
};

export function CatalogSectionBoard({
  sections,
  onRemove,
  onReorder,
  onImageChange,
}: CatalogSectionBoardProps) {
  const [dragId, setDragId] = useState<string | null>(null);
  const fileRefs = useRef<Record<string, HTMLInputElement | null>>({});

  function moveTo(targetId: string) {
    if (!dragId || dragId === targetId) return;
    const ids = sections.map((section) => section.id);
    const from = ids.indexOf(dragId);
    const to = ids.indexOf(targetId);
    if (from < 0 || to < 0) return;
    const next = [...ids];
    next.splice(from, 1);
    next.splice(to, 0, dragId);
    onReorder(next);
    setDragId(null);
  }

  return (
    <div className="catalog-section-board">
      {sections.map((section) => {
        const imageSrc = resolveMediaUrl(section.imageUrl ?? null);
        const isDragging = dragId === section.id;
        return (
          <article
            className={
              isDragging
                ? "catalog-section-card catalog-section-card--dragging"
                : "catalog-section-card"
            }
            draggable
            key={section.id}
            onDragEnd={() => setDragId(null)}
            onDragOver={(event) => {
              event.preventDefault();
              event.dataTransfer.dropEffect = "move";
            }}
            onDragStart={() => setDragId(section.id)}
            onDrop={(event) => {
              event.preventDefault();
              moveTo(section.id);
            }}
          >
            <button
              aria-label={`Reorder ${section.name}`}
              className="catalog-section-card-grip"
              draggable
              onDragStart={(event) => {
                event.stopPropagation();
                setDragId(section.id);
              }}
              type="button"
            >
              <GripVertical aria-hidden size={16} />
            </button>
            <button
              aria-label={`Change photo for ${section.name}`}
              className="catalog-section-card-photo"
              onClick={() => fileRefs.current[section.id]?.click()}
              type="button"
            >
              <input
                accept="image/*"
                className="visually-hidden"
                onChange={(event) => {
                  const file = event.target.files?.[0];
                  event.target.value = "";
                  if (file) onImageChange(section.id, file);
                }}
                ref={(node) => {
                  fileRefs.current[section.id] = node;
                }}
                type="file"
              />
              {imageSrc ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img alt="" className="catalog-section-card-photo-img" src={imageSrc} />
              ) : (
                <span className="catalog-section-card-photo-placeholder">
                  <ImageIcon aria-hidden size={22} strokeWidth={1.5} />
                </span>
              )}
            </button>
            <div className="catalog-section-card-body">
              <p className="catalog-section-card-name">{section.name}</p>
            </div>
            <button
              aria-label={`Remove ${section.name}`}
              className="catalog-section-card-remove"
              onClick={() => onRemove(section.id)}
              type="button"
            >
              <X aria-hidden size={14} />
            </button>
          </article>
        );
      })}
    </div>
  );
}
