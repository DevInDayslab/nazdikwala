import Link from 'next/link';
import { Layout } from './components';

export const metadata = { title: 'Page not found' };

export default function NotFound() {
  return (
    <Layout>
      <section className="not-found">
        <div className="shell">
          <div className="eyebrow">404</div>
          <h1 className="h1" style={{ margin: '14px auto' }}>This page wandered off.</h1>
          <p className="lead" style={{ margin: '0 auto 26px' }}>
            The page you’re looking for doesn’t exist or has moved.
          </p>
          <Link className="button" href="/">
            Back to home
          </Link>
        </div>
      </section>
    </Layout>
  );
}
