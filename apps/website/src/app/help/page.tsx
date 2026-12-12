import { Help } from '../components';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "Help Centre: Orders, Refunds & Safety | Gloxal",
  description:
    "Get help with orders, deliveries, refunds, account privacy, safety and selling on Gloxal, or contact our support team.",
  path: '/help/',
});

export default function Page() {
  return (
    <>
      <Breadcrumbs name="Help centre" path="/help/" />
      <Help />
    </>
  );
}
