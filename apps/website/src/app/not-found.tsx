import Link from 'next/link';
import { Layout } from './components';

export const metadata = { title: 'Page not found' };

export default function NotFound() {
  return (
    <Layout>
      <section className="page-hero night not-found">
        <div className="shell">
          <p className="eyebrow">404</p>
          <h1 className="display">This page wandered off.</h1>
          <p className="hero-lead">The page you’re looking for doesn’t exist or has moved.</p>
          <div className="actions">
            <Link className="button lantern large" href="/">
              Back to home
            </Link>
          </div>
        </div>
      </section>
    </Layout>
  );
}
