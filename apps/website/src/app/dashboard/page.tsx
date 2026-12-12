import { vendorPanelUrl } from '../app-links';
import { Layout, PageHero } from '../components';

export const metadata = {
  title: 'Vendor web panel',
  robots: { index: false },
};

/** A short, memorable address (`/dashboard`) that forwards to the vendor web app. */
export default function Dashboard() {
  return (
    <>
      {/* Works on any static host; the link below covers browsers that block it. */}
      <meta httpEquiv="refresh" content={`0; url=${vendorPanelUrl}`} />
      <Layout>
        <PageHero
          eyebrow="For shops"
          title="Opening your web panel…"
          lead="If nothing happens, use the button below."
        >
          <div className="actions">
            <a className="button lantern large" href={vendorPanelUrl}>
              Open vendor web panel
            </a>
          </div>
        </PageHero>
      </Layout>
    </>
  );
}
