// 組み立てたページの点検（npm run build の最後に動く）。1つでも引っかかったら公開しない
import { existsSync, readFileSync, readdirSync } from 'node:fs';

const dist = new URL('../dist/', import.meta.url);
const read = (path) => readFileSync(new URL(path, dist), 'utf8');
const site = 'https://petacal.seventh-well.com';
const errors = [];
const known = new Set(readFileSync(new URL('../src/assets/fonts/chars.txt', import.meta.url), 'utf8'));
const files = readdirSync(dist, { recursive: true }).filter((f) => f.endsWith('.html'));
const one = (html, re) => [...html.matchAll(re)].map((m) => m[1]);

for (const file of files) {
  const html = read(file);
  const path = `/${file.replace(/index\.html$/, '')}`;
  const bad = (text) => errors.push(`${path}: ${text}`);

  for (const [name, re] of [['題名', /<title>([^<]+)<\/title>/g], ['説明', /<meta name="description" content="([^"]+)"/g], ['大見出し', /<h1>(.+?)<\/h1>/gs]]) {
    if (one(html, re).length !== 1) bad(`${name}が1つではない`);
  }
  if (file !== '404.html') {
    if (one(html, /<link rel="canonical" href="([^"]+)"/g)[0] !== site + path) bad('正規アドレスが違う');
    if (!read('sitemap.xml').includes(`<loc>${site}${path}</loc>`)) bad('sitemap.xml に無い');
    for (const [, lang, href] of html.matchAll(/hreflang="(ja|en)" href="([^"]+)"/g)) {
      const other = read(`${new URL(href).pathname.slice(1)}index.html`);
      if (!other.includes(`href="${site}${path}"`)) bad(`${lang} のページから戻るリンクが無い`);
    }
  }
  const links = [...one(html, /(?:href|src)="(\/[^"#?]*)/g), ...one(html, new RegExp(`content="${site}(/[^"]*)"`, 'g'))];
  for (const link of new Set(links)) {
    if (!existsSync(new URL(`.${link}${link.endsWith('/') ? 'index.html' : ''}`, dist))) bad(`リンク先が無い ${link}`);
  }
  const text = html.replace(/<style.*?<\/style>/gs, '').replace(/&[a-z]+;|&#\d+;/g, '');
  const missing = [...new Set(text)].filter((c) => c >= ' ' && !known.has(c));
  if (missing.length) bad(`書体に無い文字 ${missing.join('')}（npm run fonts で作り直す）`);
}
const listed = one(read('sitemap.xml'), /<loc>([^<]+)<\/loc>/g).length;
if (listed !== files.length - 1) errors.push(`sitemap.xml が ${listed} 件、ページは ${files.length - 1} 件`);

if (errors.length) {
  console.error(errors.join('\n'));
  process.exit(1);
}
console.log(`点検：${files.length} ページ、問題なし`);
