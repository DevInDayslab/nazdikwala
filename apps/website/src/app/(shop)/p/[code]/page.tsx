import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import ProductDetailView from '@/components/views/product-detail';
import { loadProduct, productCard } from '@/lib/shared-link';

type Props = { params: Promise<{ code: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { code } = await params;
  return productCard(await loadProduct(code), `/p/${code}`);
}

export default async function Page({ params }: Props) {
  const { code } = await params;
  const data = await loadProduct(code);
  if (!data) notFound();
  return <ProductDetailView id={data.id} initial={data} path={`/p/${code}`} />;
}
