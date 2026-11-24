import type { Metadata, Viewport } from 'next';
import './globals.css';

const SITE = 'https://gloxal.vercel.app';
const description =
  'Gloxal helps you discover nearby shops, order, book services and chat with local businesses, and gives shops the tools to be found and grow.';

export const metadata: Metadata = {
  title: { default: 'Gloxal — Find Nearby. Grow Everywhere.', template: '%s — Gloxal' },
  description,
  metadataBase: new URL(SITE),
  openGraph: {
    title: 'Gloxal — Find Nearby. Grow Everywhere.',
    description,
    url: SITE,
    siteName: 'Gloxal',
    type: 'website',
    images: ['/gloxal-logo.jpeg'],
  },
  twitter: { card: 'summary', title: 'Gloxal', description },
};

export const viewport: Viewport = { themeColor: '#10254b', width: 'device-width', initialScale: 1 };

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
