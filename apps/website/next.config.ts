import type { NextConfig } from 'next';

const API_URL = process.env.NEXT_PUBLIC_API_URL ?? 'https://backend-production-55e64.up.railway.app';
const api = new URL(API_URL);

const nextConfig: NextConfig = {
  trailingSlash: true,
  images: {
    remotePatterns: [
      { protocol: api.protocol === 'http:' ? 'http' : 'https', hostname: api.hostname, port: api.port },
    ],
    formats: ['image/avif', 'image/webp'],
    // Shop and product photos are content addressed on the API, so keep the resized copies.
    // Only a local test API lives on a private address.
    dangerouslyAllowLocalIP: api.hostname === 'localhost',
    minimumCacheTTL: 60 * 60 * 24 * 7,
  },
  experimental: { globalNotFound: true },
};
export default nextConfig;
