import type { MetadataRoute } from 'next';

export const dynamic = 'force-static';

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: 'Gloxal',
    short_name: 'Gloxal',
    description: 'Order, book and chat with local shops near you.',
    lang: 'en-IN',
    start_url: '/',
    display: 'browser',
    background_color: '#fbf6ec',
    theme_color: '#17123f',
    icons: [
      { src: '/icon-192.png', sizes: '192x192', type: 'image/png' },
      { src: '/icon-512.png', sizes: '512x512', type: 'image/png' },
    ],
  };
}
