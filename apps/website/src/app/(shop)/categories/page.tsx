import type { Metadata } from 'next';
import { Suspense } from 'react';
import { CategoriesView } from '@/components/views/browse';
import { GridSkeleton } from '@/components/shop/bits';

export const metadata: Metadata = { title: 'Categories' };

export default function Page() {
  return (
    <Suspense fallback={<GridSkeleton />}>
      <CategoriesView />
    </Suspense>
  );
}
