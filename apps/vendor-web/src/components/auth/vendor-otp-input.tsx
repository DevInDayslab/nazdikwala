"use client";

import {
  useEffect,
  useRef,
  type ClipboardEvent,
  type KeyboardEvent,
} from "react";

import { VENDOR_OTP_LENGTH } from "@/lib/msg91-config";

type VendorOtpInputProps = {
  value: string;
  onChange: (value: string) => void;
  onComplete?: (value: string) => void;
  disabled?: boolean;
  hasError?: boolean;
};

export function VendorOtpInput({
  value,
  onChange,
  onComplete,
  disabled = false,
  hasError = false,
}: VendorOtpInputProps) {
  const inputsRef = useRef<Array<HTMLInputElement | null>>([]);
  const digitsOnly = value.replace(/\D/g, "").slice(0, VENDOR_OTP_LENGTH);

  useEffect(() => {
    inputsRef.current[0]?.focus();
  }, []);

  function commit(next: string) {
    const normalized = next.replace(/\D/g, "").slice(0, VENDOR_OTP_LENGTH);
    onChange(normalized);
    if (normalized.length === VENDOR_OTP_LENGTH) onComplete?.(normalized);
  }

  function handleChange(index: number, nextValue: string) {
    const cleaned = nextValue.replace(/\D/g, "");
    if (cleaned.length > 1) {
      const before = digitsOnly.slice(0, index);
      const after = digitsOnly.slice(index);
      commit((before + cleaned + after).slice(0, VENDOR_OTP_LENGTH));
      const focusIndex = Math.min(
        before.length + cleaned.length,
        VENDOR_OTP_LENGTH - 1,
      );
      inputsRef.current[focusIndex]?.focus();
      return;
    }
    const chars = digitsOnly.padEnd(VENDOR_OTP_LENGTH, " ").split("");
    chars[index] = cleaned.slice(-1) || " ";
    const merged = chars.join("").replace(/\s/g, "");
    commit(merged);
    if (cleaned && index < VENDOR_OTP_LENGTH - 1) {
      inputsRef.current[index + 1]?.focus();
    }
  }

  function handleKeyDown(index: number, event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === "Backspace" && !digitsOnly[index] && index > 0) {
      const chars = digitsOnly.padEnd(VENDOR_OTP_LENGTH, " ").split("");
      chars[index - 1] = " ";
      commit(chars.join("").replace(/\s/g, ""));
      inputsRef.current[index - 1]?.focus();
    }
  }

  function handlePaste(event: ClipboardEvent<HTMLInputElement>) {
    event.preventDefault();
    const pasted = event.clipboardData.getData("text").replace(/\D/g, "");
    if (!pasted) return;
    commit(pasted);
    const focusIndex = Math.min(pasted.length, VENDOR_OTP_LENGTH - 1);
    inputsRef.current[focusIndex]?.focus();
  }

  return (
    <div className={`otp-box-row${hasError ? " otp-box-row-error" : ""}`}>
      {Array.from({ length: VENDOR_OTP_LENGTH }, (_, index) => (
        <input
          aria-label={`Digit ${index + 1}`}
          autoComplete={index === 0 ? "one-time-code" : "off"}
          className="otp-box"
          disabled={disabled}
          inputMode="numeric"
          key={index}
          maxLength={1}
          onChange={(event) => handleChange(index, event.target.value)}
          onKeyDown={(event) => handleKeyDown(index, event)}
          onPaste={index === 0 ? handlePaste : undefined}
          ref={(element) => {
            inputsRef.current[index] = element;
          }}
          type="text"
          value={digitsOnly[index] ?? ""}
        />
      ))}
    </div>
  );
}
