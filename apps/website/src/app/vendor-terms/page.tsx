import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('vendor-terms');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['vendor-terms'].title} path="/vendor-terms/" />
      <LegalDoc slug="vendor-terms" />
    </>
  );
}
