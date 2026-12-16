/**
 * The page behind a shared shop or product link. WhatsApp and friends read the
 * Open Graph tags without running JavaScript, so it is rendered on the server.
 * vercel.json rewrites the link paths here.
 */
import type { IncomingMessage, ServerResponse } from 'node:http';

const API = 'https://backend-production-55e64.up.railway.app';
const SITE = 'https://www.gloxal.com';
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// Store listings, as in src/app/app-links.ts: fill both once they are live. This
// function cannot import from the Next.js source.
const STORE = { android: '', ios: '' };

type Card = {
  title: string;
  description: string;
  image?: string;
  /** Every photo of a post, shown as a swipeable strip. */
  gallery?: string[];
};

const escape = (value: string) =>
  value.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

// eslint-disable-next-line @typescript-eslint/no-explicit-any
async function get(path: string): Promise<any> {
  const response = await fetch(`${API}/v1${path}`, {
    signal: AbortSignal.timeout(4000),
  });
  return response.ok ? response.json() : null;
}

const imageUrl = (value?: string | null) =>
  value ? new URL(value, API).href : undefined;

async function shopCard(id: string): Promise<Card | null> {
  const shop = await get(
    UUID.test(id) ? `/vendors/${id}` : `/vendors/by-code/${encodeURIComponent(id)}`,
  );
  if (!shop) return null;
  const place = [shop.locality ?? shop.address, shop.city].filter(Boolean);
  return {
    title: shop.name,
    description: [...new Set(place)].join(', ') || 'Shop on Gloxal',
    image: imageUrl(shop.coverImageUrl ?? shop.imageUrl),
  };
}

async function productCard(id: string): Promise<Card | null> {
  const productId = UUID.test(id)
    ? id
    : (await get(`/products/by-code/${encodeURIComponent(id)}`))?.id;
  const product = productId ? await get(`/products/${productId}`) : null;
  if (!product) return null;
  const price = `₹${(product.priceMinor / 100).toLocaleString('en-IN')}`;
  const seller = product.seller?.name;
  return {
    title: product.name,
    description: seller ? `${price} from ${seller}` : price,
    image: imageUrl(product.imageUrl),
  };
}

async function postCard(id: string): Promise<Card | null> {
  if (!UUID.test(id)) return null;
  const post = await get(`/posts/${id}`);
  if (!post) return null;
  const images = ((post.imageUrls ?? []) as string[])
    .map((url) => imageUrl(url))
    .filter((url): url is string => Boolean(url));
  const caption = String(post.caption ?? '').trim().replace(/\s+/g, ' ');
  const shop = post.vendor?.name ?? 'a shop';
  return {
    title: `${shop} on Gloxal`,
    description:
      caption.length > 140 ? `${caption.slice(0, 137)}…` : caption || `A new post from ${shop}`,
    image: images[0],
    gallery: images.length > 1 ? images : undefined,
  };
}

async function listingCard(code: string): Promise<Card | null> {
  const listing = await get(`/listings/${encodeURIComponent(code)}`);
  if (!listing) return null;
  const price = listing.isFree ? 'Free' : `₹${listing.price.toLocaleString('en-IN')}`;
  return {
    title: listing.title,
    description: `${price} • ${listing.locality}`,
    image: imageUrl(listing.images[0]),
  };
}

function page(path: string, card: Card | null): string {
  const title = escape(card?.title ?? 'See it on Gloxal');
  const description = escape(
    card?.description ?? 'Shops and products near you, in the Gloxal app.',
  );
  const image = escape(card?.image ?? `${SITE}/icon-512.png`);
  const stores = [
    ['Get it on Google Play', STORE.android],
    ['Download on the App Store', STORE.ios],
  ]
    .filter(([, url]) => url)
    .map(([label, url]) => `<a class="store" href="${escape(url)}">${label}</a>`)
    .join('');

  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex">
<meta name="format-detection" content="telephone=no">
<title>${title} | Gloxal</title>
<meta property="og:type" content="website">
<meta property="og:site_name" content="Gloxal">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${description}">
<meta property="og:image" content="${image}">
<meta property="og:url" content="${escape(SITE + path)}">
<meta name="twitter:card" content="${card?.image ? 'summary_large_image' : 'summary'}">
<style>
body{margin:0;min-height:100vh;display:grid;place-items:center;background:#f3f4f8;color:#141a4a;font:16px/1.5 system-ui,sans-serif}
main{box-sizing:border-box;width:min(100% - 32px,400px);background:#fff;border-radius:24px;overflow:hidden;text-align:center;padding-bottom:24px}
img{display:block;width:100%;aspect-ratio:4/3;object-fit:cover}
.strip{display:flex;overflow-x:auto;scroll-snap-type:x mandatory}
.strip img{flex:0 0 100%;scroll-snap-align:center;aspect-ratio:1}
img.logo{width:96px;aspect-ratio:1;margin:32px auto 0;border-radius:20px}
h1{font-size:22px;margin:20px 24px 4px}
p{margin:0 24px 20px;color:#5b6076}
a{display:block;margin:12px 24px 0;padding:14px;border-radius:999px;text-decoration:none;font-weight:600}
.open{background:#141a4a;color:#fff}
.store{border:1px solid #141a4a;color:#141a4a}
</style>
</head>
<body>
<main>
${
  card?.gallery
    ? `<div class="strip">${card.gallery
        .map((url) => `<img src="${escape(url)}" alt="" loading="lazy">`)
        .join('')}</div>`
    : `<img${card?.image ? '' : ' class="logo"'} src="${image}" alt="">`
}
<h1>${title}</h1>
<p>${description}</p>
<a class="open" href="${escape(`gloxal://www.gloxal.com${path}`)}">View in Gloxal app</a>
${stores || '<p style="margin-top:16px">Coming soon to Google Play and the App Store.</p>'}
</main>
</body>
</html>`;
}

export default async function handler(
  request: IncomingMessage,
  response: ServerResponse,
) {
  const query = new URL(request.url ?? '/', SITE).searchParams;
  const kind = query.get('kind') ?? '';
  const id = (query.get('id') ?? '').replace(/\/+$/, '');
  const prefix = {
    b: '/b/',
    p: '/p/',
    posts: '/posts/',
    products: '/products/',
    shops: '/shops/',
    code: '/',
  }[kind];
  const valid = prefix !== undefined && /^[A-Za-z0-9-]{1,64}$/.test(id);

  let card: Card | null = null;
  if (valid) {
    const isProduct = kind === 'p' || kind === 'products';
    card = await (
      kind === 'b'
        ? listingCard(id)
        : kind === 'posts'
          ? postCard(id)
          : isProduct
            ? productCard(id)
            : shopCard(id)
    ).catch(() => null);
  }

  response.statusCode = 200;
  response.setHeader('Content-Type', 'text/html; charset=utf-8');
  // Only cache a real card, so a slow API is not remembered.
  response.setHeader(
    'Cache-Control',
    card ? 'public, s-maxage=300' : 'no-store',
  );
  response.end(page(valid ? prefix + id : '/', card));
}
