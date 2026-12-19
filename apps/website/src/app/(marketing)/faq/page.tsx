import { FAQ, faqs } from '../components';
import { Breadcrumbs, JsonLd, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "FAQ: Orders, Payments, Shops & Accounts | Gloxal",
  description:
    "Answers about using Gloxal: listing your shop, payments, order problems, reporting and blocking, deleting your account and availability in India.",
  path: '/faq/',
});

const faqData = {
  '@context': 'https://schema.org',
  '@type': 'FAQPage',
  mainEntity: faqs.map(([question, answer]) => ({
    '@type': 'Question',
    name: question,
    acceptedAnswer: { '@type': 'Answer', text: answer },
  })),
};

export default function Page() {
  return (
    <>
      <Breadcrumbs name="FAQ" path="/faq/" />
      <JsonLd data={faqData} />
      <FAQ />
    </>
  );
}
