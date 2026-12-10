import { Sell } from '../pages';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "Sell on Gloxal | List Your Shop Online",
  description:
    "List your shop on Gloxal. Get discovered nearby, manage orders and chat with customers from your phone or the vendor web panel.",
  path: '/sell-on-gloxal/',
});

export default function Page() {
  return (
    <>
      <Breadcrumbs name="Sell on Gloxal" path="/sell-on-gloxal/" />
      <Sell />
    </>
  );
}
