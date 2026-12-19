import type { Metadata, Viewport } from 'next';
import './marketing.css';
import { OG_IMAGE, SITE_NAME, SITE_URL } from './seo';

const description =
  'Gloxal helps you discover nearby shops, order, book services and chat with local businesses, and gives shops the tools to be found and grow.';

// Defaults only. Each page sets its own title, description and canonical address.
export const metadata: Metadata = {
  title: { default: 'Gloxal — Local Shops Near You', template: '%s | Gloxal' },
  description,
  metadataBase: new URL(SITE_URL),
  applicationName: SITE_NAME,
  openGraph: { siteName: SITE_NAME, type: 'website', locale: 'en_IN', images: [OG_IMAGE] },
  twitter: { card: 'summary_large_image', images: [OG_IMAGE.url] },
};

export const viewport: Viewport = { themeColor: '#17123f', width: 'device-width', initialScale: 1 };

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en-IN">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
        <link
          rel="stylesheet"
          href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500..800&family=Figtree:wght@400..700&family=Rozha+One&display=swap"
        />
      </head>
      <body>{children}</body>
    </html>
  );
}
