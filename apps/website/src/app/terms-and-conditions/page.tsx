import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('terms-and-conditions');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['terms-and-conditions'].title} path="/terms-and-conditions/" />
      <LegalDoc slug="terms-and-conditions" />
    </>
  );
}
