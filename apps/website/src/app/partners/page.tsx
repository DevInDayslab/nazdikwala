import { Partners } from '../pages';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "Partner with Gloxal | Business & Community Partners",
  description:
    "Market associations, event organisers, community groups and delivery partners: work with Gloxal to make local businesses more visible.",
  path: '/partners/',
});

export default function Page() {
  return (
    <>
      <Breadcrumbs name="Partners" path="/partners/" />
      <Partners />
    </>
  );
}
