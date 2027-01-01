// Writes the search pages, sitemap.xml and robots.txt into public/ before
// each build (npm run build). Content lives in pages.js.
import { mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { PAGES, SITE, PLAY } from './pages.js';
import { LEGAL, LEGAL_UPDATED, DRAFT } from './legal.js';

const pub = fileURLToPath(new URL('../public/', import.meta.url));
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

const css = `
:root{--orange:#ff7a00;--red:#ff0033;--grad:linear-gradient(90deg,var(--orange),var(--red));color-scheme:dark}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse 120% 60% at 50% -10%,#ff4a0055,transparent 70%),#0a0a0a;color:#fff;font:17px/1.55 system-ui,-apple-system,'Segoe UI',Roboto,sans-serif}
main{max-width:760px;margin:0 auto;padding:24px 20px 48px}a{color:#ffb36b}
.brand{display:flex;align-items:center;gap:10px;text-decoration:none;color:#fff;font-weight:800;font-size:22px}.brand img{width:36px;height:36px;border-radius:9px}
.grad{background:var(--grad);-webkit-background-clip:text;background-clip:text;color:transparent}
h1{font-size:clamp(30px,6vw,44px);line-height:1.15;margin:36px 0 12px}h2{font-size:22px;margin:36px 0 10px}
.lead{color:#cfcfcf;font-size:19px}.go{display:inline-block;margin:18px 0 6px;background:var(--grad);color:#fff;font-weight:700;padding:16px 26px;border-radius:16px;text-decoration:none;box-shadow:0 6px 24px #ff3a1a40}
.small{color:#9a9a9a;font-size:14px}ol,ul{padding-left:22px}li{margin:6px 0}
.card{background:#161616;border:1px solid #2a2a2a;border-radius:20px;padding:6px 20px;margin:12px 0}
details{border-top:1px solid #2a2a2a;padding:12px 0}details:first-child{border-top:0}summary{font-weight:600;cursor:pointer}
footer{margin-top:44px;border-top:1px solid #2a2a2a;padding-top:18px;font-size:14px;color:#9a9a9a}footer a{margin-right:14px;display:inline-block;margin-bottom:6px}`;

function page(p) {
  const url = `${SITE}/${p.slug}/`;
  const faqLd = {
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: p.faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })),
  };
  const others = PAGES.filter((o) => o !== p).map((o) => `<a href="/${o.slug}/">${esc(o.nav)}</a>`).join('');
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>${esc(p.title)} | OptiRender</title>
<meta name="description" content="${esc(p.description)}" />
<link rel="canonical" href="${url}" />
<link rel="icon" href="/icon-512.png" />
<meta property="og:title" content="${esc(p.title)}" />
<meta property="og:description" content="${esc(p.description)}" />
<meta property="og:url" content="${url}" />
<meta property="og:image" content="${SITE}/icon-512.png" />
<meta name="theme-color" content="#0a0a0a" />
<script type="application/ld+json">${JSON.stringify(faqLd)}</script>
<style>${css}</style>
</head>
<body>
<main>
<a class="brand" href="/"><img src="/icon-512.png" alt="" /><span class="grad">OptiRender</span></a>
<h1>${esc(p.h1)}</h1>
<p class="lead">${esc(p.lead)}</p>
<a class="go" href="/">Make your video, free</a>
<p class="small">No sign-up. No watermark. 3 free videos a day.</p>
<h2>How it works</h2>
<ol><li>Pick your song (MP3, M4A or WAV).</li><li>Pick your cover picture and the video shape.</li><li>Add extras, watch the live preview, then tap Make video.</li></ol>
<h2>What you get</h2>
<ul>${p.points.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>
<h2>Questions</h2>
<div class="card">${p.faq.map(([q, a]) => `<details><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('')}</div>
<a class="go" href="/">Start now</a>
<footer>
<p>More tools: ${others}</p>
<p>On Android? <a href="${PLAY}">Get OptiRender on Google Play</a></p>
<p>By Optimist Creative Studio. Your song and pictures never leave your device. <a href="/privacy/">Privacy</a> <a href="/terms/">Terms</a></p>
</footer>
</main>
</body>
</html>
`;
}

function legalPage(p) {
  const other = LEGAL.find((o) => o !== p);
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>${esc(p.title)} | OptiRender</title>
<meta name="description" content="${esc(p.description)}" />
<link rel="canonical" href="${SITE}/${p.slug}/" />
${DRAFT ? '<meta name="robots" content="noindex" />' : ''}
<link rel="icon" href="/icon-512.png" />
<meta name="theme-color" content="#0a0a0a" />
<style>${css}
.updated{color:#9a9a9a;font-size:14px;margin:0}.sum{font-size:19px;font-weight:600;color:#fff}</style>
</head>
<body>
<main>
<a class="brand" href="/"><img src="/icon-512.png" alt="" /><span class="grad">OptiRender</span></a>
<h1>${esc(p.title)}</h1>
<p class="updated">Optimist Creative Studio · Last updated ${LEGAL_UPDATED}</p>
<p class="sum">${esc(p.summary)}</p>
${p.sections.map(([h, paras]) => `<h2>${esc(h)}</h2>\n${paras.map((x) => `<p>${esc(x)}</p>`).join('\n')}`).join('\n')}
<footer>
<p><a href="/">Make a video</a><a href="/${other.slug}/">${esc(other.title)}</a></p>
</footer>
</main>
</body>
</html>
`;
}

for (const p of LEGAL) {
  mkdirSync(`${pub}${p.slug}`, { recursive: true });
  writeFileSync(`${pub}${p.slug}/index.html`, legalPage(p));
}

for (const p of PAGES) {
  mkdirSync(`${pub}${p.slug}`, { recursive: true });
  writeFileSync(`${pub}${p.slug}/index.html`, page(p));
}
const urls = ['', ...PAGES.map((p) => `${p.slug}/`), ...(DRAFT ? [] : LEGAL.map((p) => `${p.slug}/`))];
writeFileSync(`${pub}sitemap.xml`, `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${urls.map((u) => `  <url><loc>${SITE}/${u}</loc></url>`).join('\n')}
</urlset>
`);
writeFileSync(`${pub}robots.txt`, `User-agent: *\nAllow: /\nDisallow: /api/\nSitemap: ${SITE}/sitemap.xml\n`);
console.log(`Wrote ${PAGES.length} search pages, ${LEGAL.length} legal pages, sitemap.xml and robots.txt`);
