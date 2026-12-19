import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { isUuid } from '@/lib/server-api';
import ProductDetailView from '@/components/views/product-detail';
import { loadProduct, productCard } from '@/lib/shared-link';

type Props = { params: Promise<{ id: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { id } = await params;
  return productCard(await loadProduct(id), `/products/${id}`);
}

export default async function Page({ params }: Props) {
  const { id } = await params;
  const data = await loadProduct(id);
  // A slow or unreachable API must not turn a good link into a 404: the page retries in the browser.
  if (!data && !isUuid(id)) notFound();
  return <ProductDetailView id={data?.id ?? id} initial={data ?? undefined} path={`/products/${id}`} />;
}
