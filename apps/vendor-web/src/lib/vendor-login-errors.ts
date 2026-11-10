import { getApiErrorMessage } from "./api-client";

export function vendorLoginErrorMessage(
  error: unknown,
  context: "send" | "verify" | "resend" | "phone-check" | "session",
): string {
  const statusCode =
    typeof error === "object" &&
    error !== null &&
    "statusCode" in error &&
    typeof (error as { statusCode: unknown }).statusCode === "number"
      ? (error as { statusCode: number }).statusCode
      : null;

  const raw = getApiErrorMessage(error);
  const lower = raw.toLowerCase();

  if (
    (context === "phone-check" || context === "send") &&
    (statusCode === 0 ||
      (statusCode !== null && statusCode >= 500) ||
      lower.includes("not found") ||
      lower.includes("could not reach the api") ||
      lower.includes("dev proxy") ||
      lower.includes("bad gateway") ||
      lower.includes("service unavailable"))
  ) {
    return "Vendor API is unreachable. Start the backend on port 8080 (folder backend: bun run dev) or set NEXT_PUBLIC_API_BASE_URL to your deployed API in .env, then restart vendor-web.";
  }

  if (raw === "MSG91_WEB_WIDGET_NOT_CONFIGURED") {
    console.error(
      "[vendor-login] Missing NEXT_PUBLIC_MSG91_WEB_WIDGET_ID or NEXT_PUBLIC_MSG91_WEB_WIDGET_AUTH_TOKEN",
    );
    return "Sign-in isn't available right now. Please try again later.";
  }

  if (raw === "MSG91_CAPTCHA_REQUIRED") {
    return "Please complete the security check below, then try again.";
  }

  if (
    raw.toLowerCase().includes("invalid captcha") ||
    raw.toLowerCase().includes("captcha token")
  ) {
    return "Please complete the security check below, then try again.";
  }

  if (raw === "MSG91_CAPTCHA_LOCALHOST") {
    return "The security check doesn't load on localhost. Open vendor web using your computer's network address (for example http://192.168.x.x:3002/login) or a deployed preview, then try again.";
  }

  if (
    raw.toLowerCase().includes("network-error") ||
    raw.toLowerCase().includes("hcaptcha")
  ) {
    return "The security check couldn't load. Check your internet connection, turn off ad blockers for this site, then tap Retry below.";
  }

  if (
    raw.toLowerCase().includes("failed to fetch") ||
    raw.includes("MSG91_SCRIPT_LOAD_FAILED") ||
    raw.includes("MSG91_PROVIDER_LOAD")
  ) {
    return "Could not reach MSG91 to load sign-in. Restart the page after disabling ad blockers, and add this site's URL in the MSG91 web widget allowed domains.";
  }

  if (raw.includes("Route POST:") || raw.includes("NEXT_PUBLIC_API")) {
    return "We couldn't reach the server. Check your internet connection and try again.";
  }


  if (lower.includes("session expired")) {
    return "Your session expired. Please sign in again.";
  }

  if (context === "send" || context === "resend") {
    if (lower.includes("cannot be used") || lower.includes("not allowed")) {
      return raw;
    }
    if (lower.includes("invalid") && lower.includes("phone")) {
      return "Enter a valid 10-digit mobile number.";
    }
    return "We couldn't send the OTP. Please wait a moment and try again.";
  }

  if (context === "verify") {
    if (lower.includes("already verif")) {
      return "This code was already used. Tap Resend to get a new OTP.";
    }
    if (lower.includes("invalid") || lower.includes("expired")) {
      return "That code didn't work. Check the OTP and try again.";
    }
    if (lower.includes("not a vendor")) {
      return "This number isn't registered as a vendor account.";
    }
    return "We couldn't verify that code. Please try again.";
  }

  if (context === "phone-check") {
    if (lower.includes("cannot be used") || lower.includes("not allowed")) {
      return raw;
    }
    if (
      raw &&
      raw !== "Request failed" &&
      raw !== "Internal Server Error" &&
      !raw.startsWith("Could not reach the API")
    ) {
      return raw;
    }
    return "We couldn't verify this number. Please try again.";
  }

  return "Something went wrong. Please try again.";
}
