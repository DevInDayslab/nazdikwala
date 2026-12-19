/**
 * Store listings for both apps. Paste a link here once its listing is live and
 * every download button on the site switches from "Coming soon" to a real link.
 *
 * Customer links are repeated in api/share.ts (the shared-link page).
 *
 * Expected formats:
 *   ios      https://apps.apple.com/in/app/<name>/id<number>
 *   android  https://play.google.com/store/apps/details?id=<applicationId>
 *            (com.gloxal.customer and com.gloxal.vendor)
 */
export const appLinks = {
  customer: { ios: '', android: 'https://play.google.com/store/apps/details?id=com.gloxal.customer' },
  vendor: { ios: '', android: '' },
};

export type AppId = keyof typeof appLinks;

/** The web panel for shops (apps/vendor-web). `/dashboard` forwards here. */
export const vendorPanelUrl = 'https://vendor.gloxal.com';
