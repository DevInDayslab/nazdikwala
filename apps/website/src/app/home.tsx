import Link from 'next/link';
import { CtaBand, FAQList, Layout, faqs } from './components';
import { CustomerDownload, VendorDownload } from './download';
import HeroMap from './hero-map';
import { Icon, type IconName } from './icons';
import Journey from './journey';

/** Hand-painted shop boards: Hindi first, English underneath. */
const signs: [string, string, string][] = [
  ['किराना', 'Groceries', 'marigold'],
  ['मिठाई', 'Sweets', 'chilli'],
  ['दर्ज़ी', 'Tailor', 'leaf'],
  ['दवाई', 'Chemist', 'paper'],
  ['सब्ज़ी', 'Fresh veg', 'sky'],
  ['चाय', 'Chai & café', 'chilli'],
  ['सैलून', 'Salon', 'marigold'],
  ['मरम्मत', 'Repairs', 'leaf'],
  ['तोहफ़े', 'Gifts', 'paper'],
  ['खाना', 'Dinner', 'sky'],
];

const categories: [string, string, string, string?][] = [
  ['grocery-kirana', 'Grocery & kirana', 'Daily staples from the shop you already trust', 'big'],
  ['restaurant-food', 'Restaurants', 'Order in or reserve a table', 'wide'],
  ['bakery-sweets', 'Bakery & sweets', 'Fresh from the counter'],
  ['cafe-beverages', 'Cafés', 'Your next regular spot'],
  ['fruits-vegetables', 'Fruits & vegetables', 'Picked up nearby'],
  ['pharmacy-chemist', 'Chemists', 'The closest counter, found fast'],
  ['salons-grooming', 'Salons', 'Book before you walk over', 'wide'],
  ['fashion-clothing', 'Fashion', 'Browse the racks from home'],
  ['tailoring-alterations', 'Tailors', 'Stitching and alterations'],
  ['electronics-mobiles', 'Electronics', 'Mobiles and accessories'],
  ['plumbers', 'Home services', 'Plumbers and more, booked directly'],
  ['gifts-flowers', 'Gifts & flowers', 'For the plans made today'],
  ['home-decor', 'Home décor', 'Small things for your space'],
  ['jewellery', 'Jewellery', 'Local craft, up close', 'wide'],
];

const shopTools: [IconName, string, string][] = [
  ['store', 'Get discovered', 'A storefront with your photos, hours and catalogue, found by people nearby.'],
  ['bell', 'Manage orders', 'Accept, prepare and fulfil orders, with push alerts for every new one.'],
  ['chat', 'Talk to customers', 'Answer questions in chat and keep regulars coming back.'],
  ['megaphone', 'Promote your shop', 'Run ads to reach more people around you, on your budget.'],
  ['qr', 'Share your QR', 'A shop QR code that takes customers straight to your page.'],
];

const trust: [IconName, string, string][] = [
  ['shield', 'Report or block', 'Any shop or customer, straight from the chat.'],
  ['eye', 'Reviewed in 24 hours', 'Our team reviews every report and removes abusive users and content.'],
  ['card', 'Secure payments', 'Handled by Razorpay. We don’t store your card details.'],
  ['lock', 'Your data isn’t for sale', 'We never sell your personal data.'],
  ['trash', 'Leave any time', 'Delete your account and data from inside the app.'],
];

function SignStrip() {
  return (
    <div className="signs" aria-label="Shops you can find on Gloxal">
      <div className="signs-track">
        {[0, 1].map((copy) => (
          <ul key={copy} aria-hidden={copy === 1}>
            {signs.map(([hi, en, tone]) => (
              <li key={en} className={`sign ${tone}`}>
                <span lang="hi">{hi}</span>
                <small>{en}</small>
              </li>
            ))}
          </ul>
        ))}
      </div>
    </div>
  );
}

/** A decorative code pattern for the poster mock-up. It is not scannable. */
function SampleQr() {
  const cells: [number, number][] = [];
  const inFinder = (x: number, y: number) => (x < 8 && y < 8) || (x > 12 && y < 8) || (x < 8 && y > 12);
  for (let y = 0; y < 21; y++) {
    for (let x = 0; x < 21; x++) {
      if (!inFinder(x, y) && (x * 7 + y * 13 + x * y * 3) % 5 < 2) cells.push([x, y]);
    }
  }
  return (
    <svg viewBox="0 0 21 21" className="qr" aria-hidden="true">
      {cells.map(([x, y]) => (
        <rect key={`${x}-${y}`} x={x} y={y} width="1" height="1" />
      ))}
      {[
        [0, 0],
        [14, 0],
        [0, 14],
      ].map(([x, y]) => (
        <g key={`${x}-${y}`}>
          <rect x={x + 0.5} y={y + 0.5} width="6" height="6" rx="1.4" fill="none" stroke="currentColor" />
          <rect x={x + 2} y={y + 2} width="3" height="3" rx=".7" />
        </g>
      ))}
    </svg>
  );
}

export function Home() {
  return (
    <Layout>
      <section className="hero night">
        <div className="shell hero-grid">
          <div className="hero-copy">
            <p className="kicker">
              <span className="live-dot" /> Local shops, services and events in India
            </p>
            <h1 className="display">
              Order, book &amp; chat with shops{' '}
              <span className="underlined">
                down your street.
                <svg viewBox="0 0 300 18" preserveAspectRatio="none" aria-hidden="true">
                  <path d="M4 13C62 5 150 2 296 9" pathLength={1} />
                </svg>
              </span>
            </h1>
            <p className="hero-lead">
              Gloxal puts the places around you in one app, with distance, opening hours, chat and
              live order tracking.
            </p>
            <div className="actions">
              <a className="button lantern large" href="#street">
                Explore your street <Icon name="arrow" size={18} />
              </a>
              <Link className="button glass large" href="/sell-on-gloxal">
                <Icon name="store" size={18} /> I run a shop
              </Link>
            </div>
            <ul className="assurances">
              <li>
                <Icon name="check" size={16} /> Free to browse
              </li>
              <li>
                <Icon name="check" size={16} /> Pay online, or on delivery at some shops
              </li>
              <li>
                <Icon name="check" size={16} /> Report &amp; block built in
              </li>
            </ul>
          </div>
          <HeroMap />
        </div>
      </section>

      <SignStrip />

      <section className="section" id="street">
        <div className="shell">
          <div className="section-head" data-reveal>
            <div>
              <p className="eyebrow">What’s on your street</p>
              <h2 className="title">
                The whole bazaar, <em>minus the legwork.</em>
              </h2>
            </div>
            <p className="lead">
              From the morning’s vegetables to a last-minute gift, browse the shops near you before
              you step out.
            </p>
          </div>
          <ul className="bazaar">
            {categories.map(([img, name, text, size]) => (
              <li
                key={img}
                className={size ? `tile ${size}` : 'tile'}
                data-reveal
              >
                <img src={`/img/${img}.webp`} alt="" fetchPriority="low" width={640} height={640} />
                <div className="tile-label">
                  <h3>{name}</h3>
                  <p>{text}</p>
                </div>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section className="section tinted" id="how">
        <div className="shell">
          <div className="section-head solo" data-reveal>
            <div>
              <p className="eyebrow">How it works</p>
              <h2 className="title">
                From search to doorstep <em>in three steps.</em>
              </h2>
            </div>
          </div>
          <Journey />
        </div>
      </section>

      <section className="section" id="features">
        <div className="shell">
          <div className="section-head" data-reveal>
            <div>
              <p className="eyebrow">More than a catalogue</p>
              <h2 className="title">
                Ask, reserve, show up. <em>All in one place.</em>
              </h2>
            </div>
            <p className="lead">Close to home, you often want a word with the shop first. So you can.</p>
          </div>
          <div className="bento">
            <article className="feature f-chat" data-reveal>
              <div className="feature-text">
                <span className="badge">
                  <Icon name="chat" />
                </span>
                <h3>Chat with the shop</h3>
                <p>Confirm an item or follow up on an order. You can report or block from the same screen.</p>
              </div>
              <div className="demo chat-demo" aria-hidden="true">
                <p className="bubble me">Is the kaju katli fresh today?</p>
                <p className="bubble">Yes, made this morning. Shall I keep 500 g aside?</p>
                <p className="bubble me">Please do. Picking up at 6.</p>
                <p className="bubble typing">
                  <i />
                  <i />
                  <i />
                </p>
              </div>
            </article>

            <article className="feature f-book" data-reveal>
              <div className="feature-text">
                <span className="badge">
                  <Icon name="calendar" />
                </span>
                <h3>Book tables and services</h3>
                <p>Reserve directly with the business, without a round of phone calls.</p>
              </div>
              <div className="demo slot-demo" aria-hidden="true">
                <div className="slot-days">
                  <span>
                    Fri<b>12</b>
                  </span>
                  <span className="on">
                    Sat<b>13</b>
                  </span>
                  <span>
                    Sun<b>14</b>
                  </span>
                  <span>
                    Mon<b>15</b>
                  </span>
                </div>
                <div className="slot-times">
                  <span>7:00</span>
                  <span>7:30</span>
                  <span className="on">8:00</span>
                  <span>8:30</span>
                  <span>9:00</span>
                  <span>9:30</span>
                </div>
              </div>
            </article>

            <article className="feature f-events" data-reveal>
              <div className="feature-text">
                <span className="badge">
                  <Icon name="ticket" />
                </span>
                <h3>Events and tickets</h3>
                <p>See what’s happening in your neighbourhood and keep your tickets in the app.</p>
              </div>
              <div className="demo ticket-demo" aria-hidden="true">
                <div className="stub">
                  <div>
                    <small>This weekend</small>
                    <b>Neighbourhood night market</b>
                    <small>1.2 km away</small>
                  </div>
                  <span>ADMIT ONE</span>
                </div>
              </div>
            </article>

            <article className="feature f-near" data-reveal>
              <div className="feature-text">
                <span className="badge">
                  <Icon name="pin" />
                </span>
                <h3>Know before you go</h3>
                <p>Distance, hours and what’s open now, so you don’t arrive to a shutter.</p>
              </div>
              <div className="demo radar" aria-hidden="true">
                <i />
                <i />
                <i />
                <img src="/img/mark.webp" alt="" width={64} height={64} />
                <span className="blip b1">Open now</span>
                <span className="blip b2">0.4 km</span>
                <span className="blip b3">Till 10 pm</span>
              </div>
            </article>
          </div>
        </div>
      </section>

      <CustomerDownload />

      <section className="section night partner" id="shops">
        <div className="shell">
          <div className="partner-grid">
            <div data-reveal>
              <p className="eyebrow">Gloxal Partner, for shops</p>
              <h2 className="title">
                Be found by the people <em>already walking past.</em>
              </h2>
              <p className="lead">
                Your business has a story, a craft and a community. Gloxal Partner puts it in front
                of people nearby and gives you the tools to run it.
              </p>
              <ul className="tools">
                {shopTools.map(([icon, t, d]) => (
                  <li key={t}>
                    <span className="badge">
                      <Icon name={icon} />
                    </span>
                    <div>
                      <h3>{t}</h3>
                      <p>{d}</p>
                    </div>
                  </li>
                ))}
              </ul>
              <div className="actions">
                <Link className="button lantern large" href="/sell-on-gloxal">
                  List your shop <Icon name="arrow" size={18} />
                </Link>
                <Link className="button glass large" href="/vendor-terms">
                  Partner terms
                </Link>
              </div>
            </div>

            <div className="counter" data-reveal aria-hidden="true">
              <div className="order-card">
                <div className="order-head">
                  <span>
                    <Icon name="bell" size={18} /> New order
                  </span>
                  <small>just now</small>
                </div>
                <ul>
                  <li>
                    <span>Toor dal, 1 kg</span>
                    <b>× 1</b>
                  </li>
                  <li>
                    <span>Basmati rice, 5 kg</span>
                    <b>× 1</b>
                  </li>
                  <li>
                    <span>Mustard oil, 1 L</span>
                    <b>× 2</b>
                  </li>
                </ul>
                <div className="order-actions">
                  <span>Decline</span>
                  <span className="accept">Accept order</span>
                </div>
              </div>
              <div className="poster">
                <small>Scan to visit</small>
                <strong>Your shop</strong>
                <SampleQr />
                <span>
                  <img src="/img/mark.webp" alt="" width={22} height={22} /> on Gloxal
                </span>
              </div>
              <p className="counter-note">Sample screens</p>
            </div>
          </div>
          <VendorDownload />
        </div>
      </section>

      <section className="section" id="safety">
        <div className="shell">
          <div className="section-head" data-reveal>
            <div>
              <p className="eyebrow">Trust &amp; safety</p>
              <h2 className="title">
                A good neighbourhood <em>has rules.</em>
              </h2>
            </div>
            <p className="lead">
              We have zero tolerance for objectionable content and abusive users, and we give you the
              tools to stay in control. Read the{' '}
              <Link className="link" href="/community-guidelines">
                community guidelines
              </Link>
              .
            </p>
          </div>
          <ul className="trust" data-reveal>
            {trust.map(([icon, t, d]) => (
              <li key={t}>
                <span className="badge">
                  <Icon name={icon} />
                </span>
                <h3>{t}</h3>
                <p>{d}</p>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section className="section tinted">
        <div className="shell faq-grid">
          <div data-reveal>
            <p className="eyebrow">FAQ</p>
            <h2 className="title">
              Asked at <em>the counter.</em>
            </h2>
            <Link className="button outline" href="/faq">
              See all questions <Icon name="arrow" size={16} />
            </Link>
          </div>
          <div data-reveal>
            <FAQList items={faqs.slice(0, 5)} />
          </div>
        </div>
      </section>

      <CtaBand
        title="Good things are closer than you think."
        text="Have a shop on one of those streets? Put it on the map."
        href="/sell-on-gloxal"
        label="List your shop"
        secondary={{ href: '/get-started', label: 'Get started' }}
      />
    </Layout>
  );
}
