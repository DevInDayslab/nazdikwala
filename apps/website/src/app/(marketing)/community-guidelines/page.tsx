import { LegalDoc } from '../legal/[slug]/page';
import { legalDocs } from '../legal-content';
import { Breadcrumbs, legalMeta } from '../seo';

export const metadata = legalMeta('community-guidelines');

export default function Page() {
  return (
    <>
      <Breadcrumbs name={legalDocs['community-guidelines'].title} path="/community-guidelines/" />
      <LegalDoc slug="community-guidelines" />
    </>
  );
}
