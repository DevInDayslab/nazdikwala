import Link from 'next/link';
import { CtaBand, Layout, PageHero } from './components';

export function About() {
  return (
    <Layout>
      <PageHero
        eyebrow="About Gloxal"
        title="A more human way to find nearby."
        lead="Gloxal is the connective layer between people and the places that make a neighbourhood feel like home."
      />
      <section className="section">
        <div className="prose">
          <p>
            We believe local discovery should be useful, joyful and full of character. The best
            recommendation is often the one a few streets away: a new favourite café, a brilliant
            independent shop, a person who can help.
          </p>
          <p>
            Gloxal gives customers one simple place to find nearby shops, order, book and chat, and
            gives shops the tools to be found and to run their business without losing what makes
            it theirs.
          </p>
          <h2>What we stand for</h2>
          <ul>
            <li>
              <strong>Local first.</strong> Independent businesses deserve to be visible and fairly
              represented.
            </li>
            <li>
              <strong>Trust.</strong> Clear prices, honest information, and tools to report and
              block.
            </li>
            <li>
              <strong>Privacy.</strong> We never sell your personal data. See our{' '}
              <Link className="link" href="/privacy-policy">
                Privacy Policy
              </Link>
              .
            </li>
            <li>
              <strong>Simplicity.</strong> Everyday local, without the clutter.
            </li>
          </ul>
        </div>
      </section>
      <CtaBand title="Say hello." text="Questions, ideas or feedback? We’d love to hear from you." />
    </Layout>
  );
}

export function Partners() {
  return (
    <Layout>
      <PageHero
        eyebrow="Partners"
        title="Let’s make local more visible."
        lead="We partner with people and organisations who care about stronger, more connected communities."
      />
      <section className="section">
        <div className="prose">
          <p>
            From neighbourhood groups and market associations to thoughtful brands and event
            organisers, partnerships help us bring more useful local context to the people who need
            it.
          </p>
          <ul>
            <li>Local business associations and markets</li>
            <li>Event organisers and venues</li>
            <li>Community and civic groups</li>
            <li>Delivery and logistics partners</li>
          </ul>
          <p>Tell us what you’re building and what a meaningful partnership could look like.</p>
          <Link href="/contact" className="button">
            Start a conversation
          </Link>
        </div>
      </section>
    </Layout>
  );
}

const sellSteps: [string, string][] = [
  ['Download Gloxal Partner', 'Sign in with your phone number. It takes a minute.'],
  ['Set up your shop', 'Add your name, address, hours, photos and catalogue.'],
  ['Go live', 'Appear to people nearby and start receiving orders.'],
  ['Grow', 'Chat with customers, run promotions and see how you’re doing.'],
];

const sellFeatures: [string, string][] = [
  ['Your storefront', 'A page with your photos, hours, location and catalogue.'],
  ['Order management', 'Accept, prepare and complete orders with instant push alerts.'],
  ['Customer chat', 'Answer questions and build relationships, with report and block built in.'],
  ['Ads & promotion', 'Reach more people nearby with campaigns that fit your budget.'],
  ['Shop QR code', 'Share a QR that opens your Gloxal page in one scan.'],
  ['Settlements', 'Online payments are collected securely and settled to you.'],
];

export function Sell() {
  return (
    <Layout>
      <PageHero
        eyebrow="Sell on Gloxal"
        title="Small can go far."
        lead="Put your shop in front of people nearby and run it from one simple app."
      >
        <div className="actions">
          <Link className="button" href="/contact">
            Get started
          </Link>
          <Link className="button outline" href="/vendor-terms">
            Read partner terms
          </Link>
        </div>
      </PageHero>

      <section className="section">
        <div className="shell center">
          <div className="eyebrow">What you get</div>
          <h2 className="h2">Everything to run your shop.</h2>
          <div className="cards">
            {sellFeatures.map(([t, d]) => (
              <div className="card" key={t}>
                <h3>{t}</h3>
                <p className="muted">{d}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="section wash">
        <div className="shell center">
          <div className="eyebrow">Getting started</div>
          <h2 className="h2">Live in four steps.</h2>
          <div className="cards four">
            {sellSteps.map(([t, d], i) => (
              <div className="card" key={t}>
                <div className="number">{i + 1}</div>
                <h3>{t}</h3>
                <p className="muted">{d}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <CtaBand title="Ready to list your shop?" text="Tell us about your business and we’ll help you get set up." />
    </Layout>
  );
}
