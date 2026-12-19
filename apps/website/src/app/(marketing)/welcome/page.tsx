import { Home } from '../home';
import { JsonLd, organizationData, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: 'Gloxal — Order, Book & Chat with Local Shops Near You',
  description:
    'Find nearby shops, restaurants and services in India. Order for delivery or pickup, book tables and chat with local businesses with Gloxal.',
  path: '/welcome',
});

export default function Page() {
  return (
    <>
      <JsonLd data={organizationData} />
      <Home />
    </>
  );
}
