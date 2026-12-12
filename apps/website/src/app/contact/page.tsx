import { Contact } from '../components';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "Contact Gloxal Support",
  description:
    "Contact the Gloxal team with questions, feedback or support requests, as a shopper or a shop owner. Email support@gloxal.com.",
  path: '/contact/',
});

export default function Page() {
  return (
    <>
      <Breadcrumbs name="Contact" path="/contact/" />
      <Contact />
    </>
  );
}
