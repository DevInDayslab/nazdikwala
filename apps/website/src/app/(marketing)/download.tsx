import { appLinks, vendorPanelUrl, type AppId } from './app-links';
import { Icon } from './icons';
import { Screen } from './journey';

const appNames: Record<AppId, string> = { customer: 'Gloxal', vendor: 'Gloxal Partner' };

function AppleMark() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path
        fill="currentColor"
        d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701"
      />
    </svg>
  );
}

function PlayMark() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path fill="#35a9ff" d="M3.5 2.5 13 12l-9.500 9.500Z" />
      <path fill="#2fd08a" d="M3.500 2.500 16.500 9.200 13 12Z" />
      <path fill="#ff5a4d" d="M3.500 21.500 13 12l3.500 2.800Z" />
      <path fill="#ffc22e" d="m16.500 9.200 4 2.100q1.200.7 0 1.400l-4 2.100L13 12Z" />
    </svg>
  );
}

const stores = [
  { key: 'ios', name: 'App Store', live: 'Download on the', soon: 'Coming soon on the', Mark: AppleMark },
  { key: 'android', name: 'Google Play', live: 'Get it on', soon: 'Coming soon on', Mark: PlayMark },
] as const;

/** The panel's address without the protocol, for display. */
export const vendorPanelHost = new URL(vendorPanelUrl).host;

export function StoreButtons({ app, web = false }: { app: AppId; web?: boolean }) {
  return (
    <ul className="stores" aria-label={`Download ${appNames[app]}`}>
      {stores.map(({ key, name, live, soon, Mark }) => {
        const href = appLinks[app][key];
        const label = (
          <>
            <Mark />
            <span>
              <small>{href ? live : soon}</small>
              <b>{name}</b>
            </span>
          </>
        );
        return (
          <li key={key}>
            {href ? (
              <a className="store-btn" href={href}>
                {label}
              </a>
            ) : (
              <span className="store-btn soon">{label}</span>
            )}
          </li>
        );
      })}
      {web && (
        <li>
          <a className="store-btn web-panel" href={vendorPanelUrl}>
            <Icon name="monitor" size={28} />
            <span>
              <small>Web panel</small>
              <b>{vendorPanelHost}</b>
            </span>
          </a>
        </li>
      )}
    </ul>
  );
}

export function AppIcon() {
  return (
    <span className="app-icon">
      <img src="/img/mark.webp" alt="" width={64} height={64} />
    </span>
  );
}

/** Download section for the customer app. */
export function CustomerDownload() {
  return (
    <section className="section" id="download">
      <div className="shell">
        <div className="get-app" data-reveal>
          <div className="get-copy">
            <div className="app-id">
              <AppIcon />
              <span>
                <b>Gloxal</b>
                <small>For shoppers · iPhone and Android</small>
              </span>
            </div>
            <h2 className="title">Your whole street, in your pocket.</h2>
            <p>Find nearby shops, order, book and chat from one app. Browsing is free.</p>
            <StoreButtons app="customer" />
          </div>
          <div className="get-phone" aria-hidden="true">
            <div className="phone">
              <Screen step={1} />
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}

/** Download block for the shop (vendor) app. */
export function VendorDownload() {
  return (
    <div className="get-partner" id="vendor-app" data-reveal>
      <div className="get-partner-head">
        <AppIcon />
        <div>
          <small>For shops · Phone and web</small>
          <h3>Get Gloxal Partner</h3>
        </div>
        <p>
          Set up your storefront, accept orders and reply to customers from your phone, or sign in to
          the web panel on your computer.
        </p>
      </div>
      <StoreButtons app="vendor" web />
    </div>
  );
}
