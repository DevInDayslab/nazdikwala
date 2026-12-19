import { appLinks, vendorPanelUrl, type AppId } from './app-links';
import { AppleMark, PlayMark } from '@/components/shop/store-marks';
import { Icon } from './icons';
import { Screen } from './journey';

const appNames: Record<AppId, string> = { customer: 'Gloxal', vendor: 'Gloxal Partner' };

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
