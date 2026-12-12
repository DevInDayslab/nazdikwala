import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('cookie-policy');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['cookie-policy'].title} path="/cookie-policy/" />
      <LegalDoc slug="cookie-policy" />
    </>
  );
}
