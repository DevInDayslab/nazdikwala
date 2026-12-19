import type { Metadata, Viewport } from 'next';
import { Figtree } from 'next/font/google';
import Providers from '@/components/shop/providers';
import Shell from '@/components/shop/shell';
import { OG_IMAGE, SITE_NAME, SITE_URL } from '../(marketing)/seo';
import { serverGet } from '@/lib/server-api';
import './shop.css';

const figtree = Figtree({ subsets: ['latin'], variable: '--font-figtree' });

export const metadata: Metadata = {
  title: { default: 'Gloxal — Shop from stores near you', template: '%s | Gloxal' },
  description: 'Browse products, shops and services near you. Order, book and chat with local businesses on Gloxal.',
  metadataBase: new URL(SITE_URL),
  applicationName: SITE_NAME,
  openGraph: { siteName: SITE_NAME, type: 'website', locale: 'en_IN', images: [OG_IMAGE] },
  twitter: { card: 'summary_large_image', images: [OG_IMAGE.url] },
};

export const viewport: Viewport = { themeColor: '#ffffff', width: 'device-width', initialScale: 1, viewportFit: 'cover' };

export default async function ShopLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  // Categories are in the first HTML, so they never pop in.
  const categories = await serverGet('/categories', 3600);
  return (
    <html lang="en-IN" className={figtree.variable}>
      <body>
        <Providers fallback={categories ? { '/categories': categories } : {}}>
          <Shell>{children}</Shell>
        </Providers>
      </body>
    </html>
  );
}
