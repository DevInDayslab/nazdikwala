"use client";

import { useEffect, useId, useMemo, useRef, useState } from "react";
import { Check, ChevronDown } from "lucide-react";

export type CatalogSectionOption = {
  id: string;
  name: string;
};

type CatalogSectionMenuProps = {
  productName: string;
  sectionId: string | null;
  sectionName: string;
  sections: CatalogSectionOption[];
  onChange: (sectionId: string | null) => void;
};

const UNASSIGNED = "__unassigned__";

function sectionLabel(
  sectionId: string | null,
  sectionName: string,
  sections: CatalogSectionOption[],
) {
  if (!sectionId) {
    return { label: "Not assigned", tone: "unassigned" as const };
  }
  const trimmed = sectionName.trim();
  if (trimmed) {
    return { label: trimmed, tone: "assigned" as const };
  }
  const match = sections.find((row) => row.id === sectionId);
  if (match) {
    return { label: match.name, tone: "assigned" as const };
  }
  return { label: "Not available", tone: "missing" as const };
}

export function CatalogSectionMenu({
  productName,
  sectionId,
  sectionName,
  sections,
  onChange,
}: CatalogSectionMenuProps) {
  const [open, setOpen] = useState(false);
  const menuId = useId();
  const rootRef = useRef<HTMLDivElement>(null);
  const current = sectionLabel(sectionId, sectionName, sections);
  const selectedKey = sectionId ?? UNASSIGNED;

  const options = useMemo(
    () => [
      { key: UNASSIGNED, label: "Not assigned", value: null as string | null },
      ...sections.map((section) => ({
        key: section.id,
        label: section.name,
        value: section.id,
      })),
    ],
    [sections],
  );

  useEffect(() => {
    if (!open) return;
    const onPointer = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", onPointer);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onPointer);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  return (
    <div className="catalog-section-menu" ref={rootRef}>
      <button
        aria-controls={menuId}
        aria-expanded={open}
        aria-haspopup="listbox"
        aria-label={`Section for ${productName}, currently ${current.label}`}
        className={`catalog-section-trigger catalog-section-trigger--${current.tone}`}
        onClick={() => setOpen((value) => !value)}
        type="button"
      >
        <span className="catalog-section-trigger-label">{current.label}</span>
        <ChevronDown
          aria-hidden
          className={
            open
              ? "catalog-section-trigger-chevron catalog-section-trigger-chevron--open"
              : "catalog-section-trigger-chevron"
          }
          size={12}
          strokeWidth={2}
        />
      </button>
      {open ? (
        <div
          className="catalog-status-dropdown catalog-section-dropdown"
          id={menuId}
          role="listbox"
          aria-label={`Set section for ${productName}`}
        >
          {options.map((option) => {
            const selected = selectedKey === option.key;
            return (
              <button
                key={option.key}
                aria-selected={selected}
                className={
                  selected
                    ? "catalog-status-option catalog-status-option--selected"
                    : "catalog-status-option"
                }
                onClick={() => {
                  if (!selected) onChange(option.value);
                  setOpen(false);
                }}
                role="option"
                type="button"
              >
                <span
                  className={
                    option.value == null
                      ? "catalog-section-option-label catalog-section-option-label--muted"
                      : "catalog-section-option-label"
                  }
                >
                  {option.label}
                </span>
                {selected ? (
                  <Check aria-hidden size={14} strokeWidth={2.5} />
                ) : (
                  <span aria-hidden className="catalog-status-option-spacer" />
                )}
              </button>
            );
          })}
        </div>
      ) : null}
    </div>
  );
}
