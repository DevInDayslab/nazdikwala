/* What a shared link shows in WhatsApp and friends, and which record it points at. */
import type { Metadata } from 'next';
import { mediaUrl, rupees } from './format';
import { isUuid, serverGet } from './server-api';
import type { Listing, ProductDetail, ShopDetail } from './types';

export function card(path: string, title: string, description: string, image?: string | null): Metadata {
  const url = `${path}/`;
  return {
    title,
    description,
    alternates: { canonical: url },
    openGraph: { title, description, url, type: 'website', siteName: 'Gloxal', ...(image && { images: [image] }) },
    twitter: { card: image ? 'summary_large_image' : 'summary', title, description },
  };
}

export const loadShop = (idOrCode: string) =>
  serverGet<ShopDetail>(isUuid(idOrCode) ? `/vendors/${idOrCode}` : `/vendors/by-code/${encodeURIComponent(idOrCode)}`);

export async function loadProduct(idOrCode: string) {
  const id = isUuid(idOrCode) ? idOrCode : (await serverGet<{ id: string }>(`/products/by-code/${encodeURIComponent(idOrCode)}`))?.id;
  return id ? serverGet<ProductDetail>(`/products/${id}`) : null;
}

export function shopCard(shop: ShopDetail | null, path: string): Metadata {
  if (!shop) return { title: 'Shop' };
  const place = [...new Set([shop.locality ?? shop.address, shop.city].filter(Boolean))].join(', ');
  return card(path, shop.name, place || 'Shop on Gloxal', mediaUrl(shop.coverImageUrl ?? shop.imageUrl));
}

export function productCard(product: ProductDetail | null, path: string): Metadata {
  if (!product) return { title: 'Product' };
  const price = rupees(product.priceMinor);
  const seller = product.seller?.name;
  return card(path, product.name, seller ? `${price} from ${seller}` : price, mediaUrl(product.imageUrl));
}

export const loadListing = (code: string) => serverGet<Listing>(`/listings/${encodeURIComponent(code)}`);
