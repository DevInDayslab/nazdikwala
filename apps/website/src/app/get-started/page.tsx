import Link from 'next/link';
import { Layout, PageHero } from '../components';
import { AppIcon, StoreButtons, vendorPanelHost } from '../download';
import { Icon, type IconName } from '../icons';
import { Breadcrumbs, pageMeta } from '../seo';

export const metadata = pageMeta({
  title: 'Get Started | Gloxal Apps & Vendor Web Panel',
  description:
    'Choose how you use Gloxal: the shopper app, the Gloxal Partner app for shops, or the vendor web panel at vendor.gloxal.com.',
  path: '/get-started/',
});

const dashboardTools: [IconName, string][] = [
  ['bag', 'Orders and bookings'],
  ['store', 'Catalogue and store profile'],
  ['chat', 'Customer messages'],
  ['megaphone', 'Promotions'],
];

export default function GetStarted() {
  return (
    <Layout>
      <Breadcrumbs name="Get started" path="/get-started/" />
      <PageHero
        eyebrow="Get started"
        title="How will you use Gloxal?"
        lead="Download the app to shop nearby, or run your shop from your phone or your browser."
      />
      <section className="section">
        <div className="shell">
          <div className="start-grid">
            <article className="start-card shopper">
              <AppIcon />
              <p className="start-for">I’m shopping</p>
              <h2>Gloxal app</h2>
              <p>Find nearby shops, order, book and chat. Browsing is free.</p>
              <StoreButtons app="customer" />
            </article>
            <article className="start-card partner-app">
              <AppIcon />
              <p className="start-for">I run a shop · phone</p>
              <h2>Gloxal Partner app</h2>
              <p>Set up your storefront, accept orders and reply to customers on the go.</p>
              <StoreButtons app="vendor" />
            </article>
            <article className="start-card web">
              <span className="app-icon">
                <Icon name="store" size={32} />
              </span>
              <p className="start-for">I run a shop · computer</p>
              <h2>Vendor web panel</h2>
              <p>Sign in with your shop’s mobile number and manage the day from a bigger screen.</p>
              <ul>
                {dashboardTools.map(([icon, label]) => (
                  <li key={label}>
                    <Icon name={icon} size={18} /> {label}
                  </li>
                ))}
              </ul>
              <Link className="button lantern large" href="/dashboard">
                Open web panel <Icon name="arrow" size={18} />
              </Link>
              <small className="start-host">{vendorPanelHost}</small>
            </article>
          </div>
          <p className="start-help">
            Need a hand getting set up?{' '}
            <Link className="link" href="/contact">
              Contact us
            </Link>
            .
          </p>
        </div>
      </section>
    </Layout>
  );
}
