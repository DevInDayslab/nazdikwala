import Link from 'next/link';
import ContactForm from './contact-form';
import SiteHeader from './site-header';
import { SUPPORT_EMAIL } from './legal-content';

export function Footer() {
  return (
    <footer className="footer">
      <div className="shell">
        <div className="footer-grid">
          <div>
            <img className="logo" src="/gloxal-logo.jpeg" alt="Gloxal" />
            <p className="muted footer-blurb">
              The local layer for a more connected, more discoverable world. Find nearby. Grow
              everywhere.
            </p>
            <a className="footer-mail" href={`mailto:${SUPPORT_EMAIL}`}>
              {SUPPORT_EMAIL}
            </a>
          </div>
          <div>
            <h4>Explore</h4>
            <Link href="/about">About</Link>
            <Link href="/partners">Partners</Link>
            <Link href="/faq">FAQ</Link>
            <Link href="/help">Help center</Link>
          </div>
          <div>
            <h4>For business</h4>
            <Link href="/sell-on-gloxal">Sell on Gloxal</Link>
            <Link href="/vendor-terms">Partner terms</Link>
            <Link href="/contact">Contact</Link>
            <Link href="/report-an-issue">Report an issue</Link>
          </div>
          <div>
            <h4>Legal</h4>
            <Link href="/privacy-policy">Privacy policy</Link>
            <Link href="/terms-and-conditions">Terms &amp; conditions</Link>
            <Link href="/refund-policy">Refunds &amp; cancellations</Link>
            <Link href="/delivery-policy">Delivery</Link>
            <Link href="/cookie-policy">Cookies</Link>
            <Link href="/community-guidelines">Community guidelines</Link>
          </div>
        </div>
        <div className="copyright">
          <span>© 2026 Gloxal. All rights reserved.</span>
          <span>Built for local discovery in India.</span>
        </div>
      </div>
    </footer>
  );
}

export function Layout({ children }: { children: React.ReactNode }) {
  return (
    <>
      <SiteHeader />
      <main>{children}</main>
      <Footer />
    </>
  );
}

export function PageHero({
  eyebrow,
  title,
  lead,
  children,
}: {
  eyebrow: string;
  title: string;
  lead?: string;
  children?: React.ReactNode;
}) {
  return (
    <section className="page-hero">
      <div className="shell">
        <div className="eyebrow">{eyebrow}</div>
        <h1 className="h1 narrow">{title}</h1>
        {lead && <p className="lead">{lead}</p>}
        {children}
      </div>
    </section>
  );
}

export function CtaBand({
  title,
  text,
  href = '/contact',
  label = 'Talk to us',
}: {
  title: string;
  text: string;
  href?: string;
  label?: string;
}) {
  return (
    <section className="section">
      <div className="shell">
        <div className="cta-band">
          <div>
            <h2 className="h2 on-dark">{title}</h2>
            <p className="lead on-dark-muted">{text}</p>
          </div>
          <Link className="button light" href={href}>
            {label} <span>↗</span>
          </Link>
        </div>
      </div>
    </section>
  );
}

export function Contact({ title = 'We’d love to hear from you.', topic = 'General enquiry' }) {
  return (
    <Layout>
      <PageHero
        eyebrow="Get in touch"
        title={title}
        lead="Questions, feedback or something to report? Send us a note and we’ll get back to you."
      />
      <section className="section">
        <div className="shell contact-grid">
          <ContactForm topic={topic} />
          <aside className="contact-aside">
            <div className="card">
              <h3>Email</h3>
              <p className="muted">
                <a className="link" href={`mailto:${SUPPORT_EMAIL}`}>
                  {SUPPORT_EMAIL}
                </a>
              </p>
              <h3>Reporting abuse</h3>
              <p className="muted">
                In the app, open a chat and tap the report button, or block the user. Our team
                reviews reports within 24 hours.
              </p>
              <h3>Account deletion</h3>
              <p className="muted">
                You can delete your account any time from Profile (customers) or Store profile
                settings (shops).
              </p>
            </div>
          </aside>
        </div>
      </section>
    </Layout>
  );
}

export const faqs: [string, string][] = [
  [
    'What is Gloxal?',
    'Gloxal is a local marketplace that helps you discover nearby shops, order products, book services and dining, join events and chat with businesses around you — all in one app.',
  ],
  [
    'Is Gloxal free to use?',
    'Browsing and discovering shops is free for customers. Shops see applicable fees in the Gloxal Partner app before they commit to anything.',
  ],
  [
    'How do I list my shop?',
    'Download the Gloxal Partner app, sign in with your phone number, add your shop details and catalogue, and start receiving orders. See “Sell on Gloxal” for details, or contact us if you need a hand.',
  ],
  [
    'How do payments work?',
    'Online payments are processed securely by our payment partner, Razorpay. Gloxal never stores your card, UPI or bank details. Some shops also offer pay-on-delivery.',
  ],
  [
    'What if something is wrong with my order?',
    'Report it from the order screen with a photo if you can. The shop or our support team will arrange a replacement or refund. See our Refund & Cancellation Policy.',
  ],
  [
    'How do I report or block someone?',
    'Open the chat and use the report or block button. Blocking removes the conversation immediately. Our team reviews reports within 24 hours and removes abusive users and content.',
  ],
  [
    'How do I delete my account?',
    'Customers: Profile → Delete account. Shops: Store profile settings → Delete account. Deletion permanently removes your personal data, except records we must keep by law.',
  ],
  [
    'Where is Gloxal available?',
    'Gloxal is built for local discovery in India. Availability depends on the shops active in your area.',
  ],
];

export function FAQList({ items = faqs }: { items?: [string, string][] }) {
  return (
    <div className="prose">
      {items.map(([q, a]) => (
        <details className="faq" key={q}>
          <summary>{q}</summary>
          <p>{a}</p>
        </details>
      ))}
    </div>
  );
}

export function FAQ() {
  return (
    <Layout>
      <PageHero
        eyebrow="Questions, answered"
        title="The useful stuff."
        lead="Quick answers about using Gloxal as a customer or a shop."
      />
      <section className="section">
        <FAQList />
      </section>
      <CtaBand title="Still need a hand?" text="Our team is happy to help." />
    </Layout>
  );
}

export function Help() {
  const topics: [string, string, string][] = [
    ['Orders & delivery', 'Track an order, change an address or report a missing item.', '/delivery-policy'],
    ['Refunds & cancellations', 'How cancellations and refunds work.', '/refund-policy'],
    ['Account & privacy', 'Your data, permissions and deleting your account.', '/privacy-policy'],
    ['Safety', 'Report abuse, block users and our community standards.', '/community-guidelines'],
    ['Selling on Gloxal', 'Set up a shop, manage orders and grow.', '/sell-on-gloxal'],
    ['Report an issue', 'Something broken or unsafe? Tell us.', '/report-an-issue'],
  ];
  return (
    <Layout>
      <PageHero
        eyebrow="Help center"
        title="How can we help?"
        lead="Find answers fast, or reach our team directly."
      />
      <section className="section">
        <div className="shell">
          <div className="cards two-row">
            {topics.map(([t, d, href]) => (
              <Link className="card" href={href} key={t}>
                <h3>{t}</h3>
                <p className="muted">{d}</p>
              </Link>
            ))}
          </div>
        </div>
      </section>
      <section className="section tight">
        <div className="shell center">
          <h2 className="h2">Popular questions</h2>
        </div>
        <FAQList items={faqs.slice(0, 5)} />
      </section>
      <CtaBand title="Talk to a person." text={`Write to ${SUPPORT_EMAIL} or use the contact page.`} />
    </Layout>
  );
}
