"use client";

import { useEffect, useId, useRef, useState } from "react";
import { Check, ChevronDown } from "lucide-react";

type CatalogStatusMenuProps = {
  available: boolean;
  name: string;
  onChange: (isAvailable: boolean) => void;
};

const OPTIONS = [
  { value: true, label: "Available" },
  { value: false, label: "Unavailable" },
] as const;

export function CatalogStatusMenu({
  available,
  name,
  onChange,
}: CatalogStatusMenuProps) {
  const [open, setOpen] = useState(false);
  const menuId = useId();
  const rootRef = useRef<HTMLDivElement>(null);
  const currentLabel = available ? "Available" : "Unavailable";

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
    <div className="catalog-status-menu" ref={rootRef}>
      <button
        aria-controls={menuId}
        aria-expanded={open}
        aria-haspopup="listbox"
        aria-label={`Availability for ${name}, currently ${currentLabel}`}
        className={
          available
            ? "catalog-status-trigger catalog-status-trigger--on"
            : "catalog-status-trigger catalog-status-trigger--off"
        }
        onClick={() => setOpen((value) => !value)}
        type="button"
      >
        {available ? (
          <Check
            aria-hidden
            className="catalog-status-trigger-check"
            size={12}
            strokeWidth={2.5}
          />
        ) : null}
        <span>{currentLabel}</span>
        <ChevronDown
          aria-hidden
          className={
            open
              ? "catalog-status-trigger-chevron catalog-status-trigger-chevron--open"
              : "catalog-status-trigger-chevron"
          }
          size={12}
          strokeWidth={2}
        />
      </button>
      {open ? (
        <div
          className="catalog-status-dropdown"
          id={menuId}
          role="listbox"
          aria-label={`Set availability for ${name}`}
        >
          {OPTIONS.map((option) => {
            const selected = available === option.value;
            return (
              <button
                key={option.label}
                aria-selected={selected}
                className={
                  selected
                    ? `catalog-status-option catalog-status-option--selected catalog-status-option--${
                        option.value ? "available" : "unavailable"
                      }`
                    : `catalog-status-option catalog-status-option--${
                        option.value ? "available" : "unavailable"
                      }`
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
                    option.value
                      ? "catalog-status-option-label catalog-status-option-label--on"
                      : "catalog-status-option-label catalog-status-option-label--off"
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
