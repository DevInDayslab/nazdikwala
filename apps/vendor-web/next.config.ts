import type { NextConfig } from "next";
import path from "node:path";
import { fileURLToPath } from "node:url";

import { resolveDevProxyUpstream } from "./src/lib/vendor-web-env-files";

const vendorWebDir = path.dirname(fileURLToPath(import.meta.url));

const msg91Hosts =
  "https://verify.msg91.com https://verify.phone91.com https://control.msg91.com https://msg91backup.phone91.com https://test.msg91.com https://pass.hostnsoft.com https://passbknd.hostnsoft.com";

const hcaptchaHosts =
  "https://js.hcaptcha.com https://newassets.hcaptcha.com https://hcaptcha.com https://*.hcaptcha.com";

/** Production CSP — explicit hosts for MSG91 + hCaptcha. */
const loginContentSecurityPolicyProduction = [
  "default-src 'self'",
  `script-src 'self' 'unsafe-inline' 'unsafe-eval' ${msg91Hosts} ${hcaptchaHosts} https://cdnjs.cloudflare.com https://www.google.com https://www.gstatic.com`,
  `style-src 'self' 'unsafe-inline' ${hcaptchaHosts} https://fonts.googleapis.com`,
  `style-src-elem 'self' 'unsafe-inline' ${hcaptchaHosts} https://fonts.googleapis.com`,
  "img-src 'self' data: blob: https:",
  "font-src 'self' data: https://fonts.gstatic.com",
  `frame-src 'self' ${hcaptchaHosts} https://www.google.com https://www.recaptcha.net`,
  `child-src 'self' ${hcaptchaHosts} https://www.google.com`,
  `worker-src 'self' blob: ${hcaptchaHosts}`,
  `connect-src 'self' http://127.0.0.1:* http://localhost:* ${msg91Hosts} ${hcaptchaHosts} https://api.hcaptcha.com https://api2.hcaptcha.com https://ipinfo.io https://api.db-ip.com wss: https:`,
].join("; ");

/**
 * Local dev CSP — allow third-party widget fetches (hCaptcha uses many edge hosts).
 * Before CSP was added, login worked; strict lists caused captcha network-error in dev.
 */
const loginContentSecurityPolicyDevelopment = [
  "default-src 'self'",
  "script-src 'self' 'unsafe-inline' 'unsafe-eval' https:",
  "style-src 'self' 'unsafe-inline' https:",
  "style-src-elem 'self' 'unsafe-inline' https:",
  "img-src 'self' data: blob: https:",
  "font-src 'self' data: https:",
  "frame-src 'self' https:",
  "child-src 'self' https:",
  "worker-src 'self' blob: https:",
  "connect-src 'self' ws: wss: http://127.0.0.1:* http://localhost:* https:",
].join("; ");

const loginContentSecurityPolicy =
  process.env.NODE_ENV === "production"
    ? loginContentSecurityPolicyProduction
    : loginContentSecurityPolicyDevelopment;

const nextConfig: NextConfig = {
  /** Allow dev + HMR when opening the app via LAN IP (e.g. 192.168.x.x:3002). */
  allowedDevOrigins: [
    "localhost:3000",
    "localhost:3002",
    "127.0.0.1:3000",
    "127.0.0.1:3002",
    "192.168.1.34:3000",
    "192.168.1.34:3002",
    "localhost",
    "127.0.0.1",
    "192.168.1.34",
  ],
  async rewrites() {
    const upstream = resolveDevProxyUpstream(vendorWebDir);
    if (process.env.NODE_ENV !== "production") {
      console.log(`[vendor-web] /api/v1 proxy → ${upstream}/v1`);
    }
    return [
      {
        source: "/api/v1/:path*",
        destination: `${upstream}/v1/:path*`,
      },
    ];
  },
  async headers() {
    return [
      {
        source: "/login",
        headers: [
          {
            key: "Content-Security-Policy",
            value: loginContentSecurityPolicy,
          },
        ],
      },
    ];
  },
};

export default nextConfig;
