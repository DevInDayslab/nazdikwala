import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('privacy-policy');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['privacy-policy'].title} path="/privacy-policy/" />
      <LegalDoc slug="privacy-policy" />
    </>
  );
}
