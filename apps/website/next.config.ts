import type { NextConfig } from 'next';

// Static export. `trailingSlash` emits `/route/index.html` so deep links such as
// /privacy-policy and /contact resolve on static hosts instead of returning 404.
const nextConfig: NextConfig = {
  output: 'export',
  trailingSlash: true,
  images: { unoptimized: true },
};
export default nextConfig;
