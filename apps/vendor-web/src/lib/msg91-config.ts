export const VENDOR_OTP_LENGTH = 6;

/** MSG91 Login with OTP — web widget (not the mobile widget used by Flutter). */
export function isMsg91WebConfigured() {
  return msg91WebWidgetId().length > 0 && msg91WebWidgetAuthToken().length > 0;
}

export function msg91WebWidgetId() {
  return process.env.NEXT_PUBLIC_MSG91_WEB_WIDGET_ID?.trim() ?? "";
}

export function msg91WebWidgetAuthToken() {
  return process.env.NEXT_PUBLIC_MSG91_WEB_WIDGET_AUTH_TOKEN?.trim() ?? "";
}
