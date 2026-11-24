import Link from 'next/link';
import { CtaBand, FAQList, Layout, faqs } from './components';

const features: [string, string, string][] = [
  ['📍', 'Discover nearby', 'Find shops, restaurants and services around you, with distance, hours and what’s open now.'],
  ['🛍️', 'Order for delivery or pickup', 'Browse a shop’s catalogue, check out in a few taps and track your order live.'],
  ['📅', 'Book tables and services', 'Reserve a table or book a service directly with local businesses.'],
  ['💬', 'Chat with shops', 'Ask a question, confirm an item or follow up on an order, right in the app.'],
  ['🎟️', 'Events and tickets', 'See what’s happening in your neighbourhood and get tickets in one place.'],
  ['🛡️', 'Safe by design', 'Report or block anyone from a chat. Our team reviews every report within 24 hours.'],
];

const steps: [string, string, string][] = [
  ['1', 'Open Gloxal', 'Sign in with your phone number, Apple or Google and share your location.'],
  ['2', 'Find what you need', 'Search or browse nearby shops, products, services and events.'],
  ['3', 'Order or book', 'Pay online or on delivery, chat with the shop and track it to your door.'],
];

const shopTools: [string, string][] = [
  ['Get discovered', 'A storefront with your photos, hours and catalogue, found by people nearby.'],
  ['Manage orders', 'Accept, prepare and fulfil orders, with push alerts for every new one.'],
  ['Talk to customers', 'Answer questions in chat and keep regulars coming back.'],
  ['Promote your shop', 'Run ads to reach more people around you, on your budget.'],
  ['Share your QR', 'A shop QR code that takes customers straight to your page.'],
];

export function Home() {
  return (
    <Layout>
      <section className="hero">
        <div className="shell hero-grid">
          <div>
            <div className="eyebrow">Local, with a bigger point of view</div>
            <h1 className="h1">Good things are closer than you think.</h1>
            <p className="lead">
              Gloxal brings nearby shops, products, services and events into one beautifully simple
              app, for the people looking and the people building something worth finding.
            </p>
            <div className="actions">
              <Link className="button" href="/about">
                Discover Gloxal <span>↗</span>
              </Link>
              <Link className="button outline" href="/sell-on-gloxal">
                List your shop
              </Link>
            </div>
            <ul className="pill-row" aria-label="What you can do">
              <li>Order</li>
              <li>Book</li>
              <li>Chat</li>
              <li>Events</li>
            </ul>
          </div>
          <div className="hero-art" aria-hidden="true">
            <div className="orb" />
            <div className="float-card one">✦ Made for nearby</div>
            <div className="phone">
              <div className="phone-top" />
              <h3>Good morning.</h3>
              <p>See what’s happening around you.</p>
              <div className="search">⌕ Search your neighbourhood</div>
              <div className="chips">
                <span className="chip">All nearby</span>
                <span className="chip">Open now</span>
              </div>
              <div className="store">
                <div className="store-icon" />
                <div>
                  <b>Common Ground</b>
                  <small>☕ Coffee · 0.4 km</small>
                </div>
              </div>
              <div className="store">
                <div
                  className="store-icon"
                  style={{ background: 'linear-gradient(135deg,#ffbf73,#ff7592)' }}
                />
                <div>
                  <b>Fresh &amp; Found</b>
                  <small>✦ Groceries · 0.7 km</small>
                </div>
              </div>
            </div>
            <div className="float-card two">● Your corner, connected</div>
          </div>
        </div>
      </section>

      <section className="section" id="features">
        <div className="shell center">
          <div className="eyebrow">Everything local</div>
          <h2 className="h2">
            Your neighbourhood,
            <br />
            with more possibility.
          </h2>
          <p className="lead">
            One app for the everyday things you do close to home.
          </p>
          <div className="cards">
            {features.map(([icon, t, d]) => (
              <div className="card" key={t}>
                <div className="icon-badge" aria-hidden="true">
                  {icon}
                </div>
                <h3>{t}</h3>
                <p className="muted">{d}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="section wash">
        <div className="shell center">
          <div className="eyebrow">How it works</div>
          <h2 className="h2">From search to doorstep in three steps.</h2>
          <div className="cards three">
            {steps.map(([n, t, d]) => (
              <div className="card" key={n}>
                <div className="number">{n}</div>
                <h3>{t}</h3>
                <p className="muted">{d}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="section dark">
        <div className="shell split">
          <div>
            <div className="eyebrow" style={{ color: 'var(--cyan)' }}>
              For the people who make places special
            </div>
            <h2 className="h2">Small can go far.</h2>
            <p className="lead muted">
              Your business has a story, a craft and a community. The Gloxal Partner app gives it a
              place to be discovered, and the tools to run it.
            </p>
            <div className="actions">
              <Link className="button light" href="/sell-on-gloxal">
                Explore business tools ↗
              </Link>
            </div>
          </div>
          <div className="steps">
            {shopTools.map(([t, d], i) => (
              <div className="step" key={t}>
                <div className="number">{i + 1}</div>
                <div>
                  <h3>{t}</h3>
                  <p className="muted">{d}</p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="section">
        <div className="shell center">
          <div className="eyebrow">Two apps, one neighbourhood</div>
          <h2 className="h2">Built for both sides of local.</h2>
          <div className="cards two">
            <div className="card app-card">
              <div className="app-tag">For customers</div>
              <h3>Gloxal</h3>
              <p className="muted">
                Discover, order, book and chat with the shops around you. Sign in with your phone
                number, Apple or Google.
              </p>
              <Link className="link" href="/faq">
                How it works →
              </Link>
            </div>
            <div className="card app-card">
              <div className="app-tag alt">For shops</div>
              <h3>Gloxal Partner</h3>
              <p className="muted">
                Run your storefront, manage orders and talk to customers from one simple app.
              </p>
              <Link className="link" href="/sell-on-gloxal">
                List your shop →
              </Link>
            </div>
          </div>
        </div>
      </section>

      <section className="section wash">
        <div className="shell split">
          <div>
            <div className="eyebrow">Trust &amp; safety</div>
            <h2 className="h2">Respectful by default.</h2>
            <p className="lead">
              We have zero tolerance for objectionable content and abusive users, and we give you
              the tools to stay in control.
            </p>
            <div className="actions">
              <Link className="button outline" href="/community-guidelines">
                Community guidelines
              </Link>
            </div>
          </div>
          <ul className="check-list">
            <li>Report or block any shop or customer from a chat.</li>
            <li>Our team reviews every report within 24 hours.</li>
            <li>Delete your account and data any time, in the app.</li>
            <li>We never sell your personal data.</li>
            <li>Payments handled securely by Razorpay. We don’t store card details.</li>
          </ul>
        </div>
      </section>

      <section className="section">
        <div className="shell center">
          <div className="eyebrow">FAQ</div>
          <h2 className="h2">Quick answers.</h2>
        </div>
        <FAQList items={faqs.slice(0, 4)} />
        <div className="center" style={{ marginTop: 18 }}>
          <Link className="link" href="/faq">
            See all questions →
          </Link>
        </div>
      </section>

      <CtaBand
        title="Ready to get closer to home?"
        text="Tell us about your shop, or ask us anything about Gloxal."
      />
    </Layout>
  );
}
