import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('refund-policy');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['refund-policy'].title} path="/refund-policy/" />
      <LegalDoc slug="refund-policy" />
    </>
  );
}
