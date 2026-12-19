import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import ShopDetailView from '@/components/views/shop-detail';
import { loadShop, shopCard } from '@/lib/shared-link';

/* gloxal.com/GX-SHARMA-543210, the short link printed on shop QR codes. */
type Props = { params: Promise<{ code: string }> };
const isShopCode = (code: string) => /^(GX|NW)-[A-Za-z0-9-]{1,60}$/.test(code);

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { code } = await params;
  return isShopCode(code) ? shopCard(await loadShop(code), `/${code}`) : {};
}

export default async function Page({ params }: Props) {
  const { code } = await params;
  const shop = isShopCode(code) ? await loadShop(code) : null;
  if (!shop) notFound();
  return <ShopDetailView id={shop.id} initial={shop} path={`/${code}`} />;
}
