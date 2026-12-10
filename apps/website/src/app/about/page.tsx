import { About } from '../pages';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: "About Gloxal | Local Discovery in India",
  description:
    "Why Gloxal exists: to help people find nearby shops, order, book and chat, and to give independent businesses the tools to be seen and grow.",
  path: '/about/',
});

export default function Page() {
  return (
    <>
      <Breadcrumbs name="About" path="/about/" />
      <About />
    </>
  );
}
