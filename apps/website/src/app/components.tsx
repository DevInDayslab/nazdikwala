import Link from 'next/link';
import ContactEmail from './contact-email';
import { Icon, type IconName } from './icons';
import Reveal from './reveal';
import SiteHeader from './site-header';
import { SUPPORT_EMAIL } from './legal-content';

export function Footer() {
  return (
    <footer className="footer night">
      <div className="shell">
        <p className="footer-slogan">
          Find nearby. <em>Grow everywhere.</em>
        </p>
        <div className="footer-grid">
          <div>
            <img className="footer-logo" src="/img/wordmark-light.webp" alt="Gloxal" width={480} height={161} />
            <p className="footer-blurb">
              The local layer for a more connected, more discoverable world.
            </p>
            <a className="footer-mail" href={`mailto:${SUPPORT_EMAIL}`}>
              <Icon name="mail" size={18} /> {SUPPORT_EMAIL}
            </a>
          </div>
          <div>
            <h2>Explore</h2>
            <Link href="/get-started">Get started</Link>
            <Link href="/about">About</Link>
            <Link href="/partners">Partners</Link>
            <Link href="/faq">FAQ</Link>
            <Link href="/help">Help center</Link>
          </div>
          <div>
            <h2>For business</h2>
            <Link href="/sell-on-gloxal">Sell on Gloxal</Link>
            <Link href="/sell-on-gloxal#vendor-app">Get the Partner app</Link>
            <Link href="/dashboard">Vendor web panel</Link>
            <Link href="/vendor-terms">Partner terms</Link>
            <Link href="/contact">Contact</Link>
            <Link href="/report-an-issue">Report an issue</Link>
          </div>
          <div>
            <h2>Legal</h2>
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
          <span>
            Powered by{' '}
            <a className="powered" href="https://www.devindays.com" target="_blank" rel="noopener">
              DevInDays
            </a>
          </span>
        </div>
      </div>
    </footer>
  );
}

export function Layout({ children }: { children: React.ReactNode }) {
  return (
    <>
      <a className="skip" href="#main">
        Skip to content
      </a>
      <SiteHeader />
      <main id="main">{children}</main>
      <Footer />
      <Reveal />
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
    <section className="page-hero night">
      <div className="shell">
        <p className="eyebrow">{eyebrow}</p>
        <h1 className="display">{title}</h1>
        {lead && <p className="hero-lead">{lead}</p>}
        {children}
      </div>
    </section>
  );
}

export function CtaBand({
  title,
  text,
  href = '/contact',
  label = 'Contact us',
  secondary,
}: {
  title: string;
  text: string;
  href?: string;
  label?: string;
  secondary?: { href: string; label: string };
}) {
  return (
    <section className="cta-section">
      <div className="shell">
        <div className="cta-band" data-reveal>
          <img src="/img/mark.webp" alt="" className="cta-mark" width={320} height={320} loading="lazy" />
          <h2 className="title">{title}</h2>
          <p>{text}</p>
          <div className="actions">
            <Link className="button large" href={href}>
              {label} <Icon name="arrow" size={18} />
            </Link>
            {secondary && (
              <Link className="button outline large" href={secondary.href}>
                {secondary.label}
              </Link>
            )}
          </div>
        </div>
      </div>
    </section>
  );
}

export function Contact({
  title = 'We’d love to hear from you.',
  topic,
}: {
  title?: string;
  topic?: string;
}) {
  return (
    <Layout>
      <PageHero
        eyebrow="Get in touch"
        title={title}
        lead="Questions, feedback or something to report? Email us and we’ll get back to you."
      />
      <section className="section">
        <div className="shell contact-grid">
          <ContactEmail first={topic} />
          <aside className="contact-aside">
            <div className="info-card">
              <span className="badge">
                <Icon name="shield" />
              </span>
              <h2>Reporting abuse</h2>
              <p>
                In the app, open a chat and tap the report button, or block the user. Our team
                reviews reports within 24 hours.
              </p>
            </div>
            <div className="info-card">
              <span className="badge">
                <Icon name="trash" />
              </span>
              <h2>Account deletion</h2>
              <p>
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
    <div className="faq-list">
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
        <div className="shell narrow">
          <FAQList />
        </div>
      </section>
      <CtaBand title="Still need a hand?" text="Our team is happy to help." />
    </Layout>
  );
}

export function Help() {
  const topics: [IconName, string, string, string][] = [
    ['bag', 'Orders & delivery', 'Track an order, change an address or report a missing item.', '/delivery-policy'],
    ['card', 'Refunds & cancellations', 'How cancellations and refunds work.', '/refund-policy'],
    ['lock', 'Account & privacy', 'Your data, permissions and deleting your account.', '/privacy-policy'],
    ['shield', 'Safety', 'Report abuse, block users and our community standards.', '/community-guidelines'],
    ['store', 'Selling on Gloxal', 'Set up a shop, manage orders and grow.', '/sell-on-gloxal'],
    ['megaphone', 'Report an issue', 'Something broken or unsafe? Tell us.', '/report-an-issue'],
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
          <div className="grid three">
            {topics.map(([icon, t, d, href]) => (
              <Link className="info-card linked" href={href} key={t}>
                <span className="badge">
                  <Icon name={icon} />
                </span>
                <h2>{t}</h2>
                <p>{d}</p>
                <span className="go">
                  <Icon name="arrow" size={18} />
                </span>
              </Link>
            ))}
          </div>
        </div>
      </section>
      <section className="section tinted">
        <div className="shell narrow">
          <h2 className="title center">Popular questions</h2>
          <FAQList items={faqs.slice(0, 5)} />
        </div>
      </section>
      <CtaBand title="Talk to a person." text={`Write to ${SUPPORT_EMAIL} or use the contact page.`} />
    </Layout>
  );
}
