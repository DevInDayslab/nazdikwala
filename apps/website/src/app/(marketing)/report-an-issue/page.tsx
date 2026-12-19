import { Contact } from '../components';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "Report an Issue | Gloxal",
  description:
    "Report something broken, unsafe or abusive on Gloxal. Our team reviews reports within 24 hours.",
  path: '/report-an-issue/',
});

export default function Page() {
  return (
    <>
      <Breadcrumbs name="Report an issue" path="/report-an-issue/" />
      <Contact title="Report an issue." topic="report" />
    </>
  );
}
