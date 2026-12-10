import { notFound } from 'next/navigation';
import { Layout, PageHero } from '../../components';
import { SUPPORT_EMAIL, legalDocs } from '../../legal-content';
import { legalMeta } from '../../seo';

export function generateStaticParams() {
  return Object.keys(legalDocs).map((slug) => ({ slug }));
}

export async function generateMetadata({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  return legalDocs[slug] ? legalMeta(slug) : {};
}

const slugId = (h: string) => h.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

export function LegalDoc({ slug }: { slug: string }) {
  const doc = legalDocs[slug];
  if (!doc) return notFound();
  return (
    <Layout>
      <PageHero eyebrow={`Legal · Last updated ${doc.updated}`} title={doc.title} lead={doc.summary} />
      <section className="section">
        <div className="shell legal-grid">
          <nav className="toc" aria-label="On this page">
            <b>On this page</b>
            {doc.sections.map((s) => (
              <a key={s.h} href={`#${slugId(s.h)}`}>
                {s.h}
              </a>
            ))}
          </nav>
          <article className="prose legal">
            {doc.sections.map((s) => (
              <section key={s.h} id={slugId(s.h)}>
                <h2>{s.h}</h2>
                {s.p?.map((t) => <p key={t}>{t}</p>)}
                {s.ul && (
                  <ul>
                    {s.ul.map((t) => <li key={t}>{t}</li>)}
                  </ul>
                )}
              </section>
            ))}
            <p className="legal-foot">
              Questions? Email <a className="link" href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>.
            </p>
          </article>
        </div>
      </section>
    </Layout>
  );
}

export default async function Legal({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  return <LegalDoc slug={slug} />;
}
