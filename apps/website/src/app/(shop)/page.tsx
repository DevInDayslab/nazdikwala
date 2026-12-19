import type { Metadata } from 'next';
import HomeView from '@/components/views/home';
import { JsonLd, organizationData, pageMeta } from '../(marketing)/seo';

export const metadata: Metadata = pageMeta({
  title: 'Gloxal — Shop, Book & Chat with Local Shops Near You',
  description: 'Browse products, shops, restaurants and services near you in India. Order for delivery or pickup and chat with local businesses.',
  path: '/',
});

export default function Page() {
  return (
    <>
      <JsonLd data={organizationData} />
      <HomeView />
    </>
  );
}
