import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('delivery-policy');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['delivery-policy'].title} path="/delivery-policy/" />
      <LegalDoc slug="delivery-policy" />
    </>
  );
}
