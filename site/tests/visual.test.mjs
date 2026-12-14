// Tour and pickup rendering, with the same public proof and safety checks as the
// rest of the site. All media references must work from the static output.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { build } from '../scripts/build.mjs';

process.env.SITE_DIST = join(process.cwd(), '.test-dist-visual');
const { dist, pages } = build({ quiet: true });
const html = Object.fromEntries(pages.map(({locale, out}) => [locale.code, readFileSync(out, 'utf8')]));
const LOCALES = Object.keys(html);
const locale = (code) => pages.find(p => p.locale.code === code).locale;
const escapeText = text => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

test('the device showcase and shortcuts link to the corresponding tour panels', () => {
  for (const [code, doc] of Object.entries(html)) {
    const hero = doc.match(/<section\b[^>]*\bid="top"[\s\S]*?<\/section>/)[0];
    assert.match(hero, /studio-small\.webp 840w, [^"]+studio\.webp 1536w/);
    for (const dest of ['online', 'showcase']) assert.ok(hero.includes('href="#' + dest + '"'));
    for (const src of ['pos-' + code, 'kiosk-' + code, 'maps-site']) {
      assert.ok(hero.includes('/assets/tour/' + src + '.webp'), 'missing hero screen ' + src);
    }
    const shortcuts = doc.match(/<nav\b[^>]*shortcuts[^>]*>[\s\S]*?<\/nav>/)[0];
    for (const { id } of locale(code).screens) {
      assert.ok(shortcuts.includes('data-tab="' + id + '"'));
      assert.ok(doc.includes('data-screen="' + id + '"'));
      assert.ok(doc.includes('id="panel-' + id + '"'));
    }
    const login = doc.match(/<a\b[^>]*class="link-login"[^>]*>/)?.[0];
    assert.ok(login && login.includes('aria-label='), 'named login link');
    const footer = doc.slice(doc.indexOf('<footer'));
    assert.ok(footer.includes('href="#business"') && footer.indexOf('href="#business"') < footer.indexOf('href="#features"'));
    assert.equal((doc.match(/<li\b[^>]*benefit-card/g) || []).length, 6);
  }
});

test('the gallery contains each product and its local screen captures', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { screens } = locale(code);
    assert.deepEqual(screens.map(s => s.id), ['pos', 'dashboard', 'kiosk', 'kds', 'website']);
    assert.match(doc, /<dialog\b[^>]*\bid="viewer"/);
    const tour = doc.match(/<section\b[^>]*\bid="showcase"[\s\S]*?<\/section>/)[0];
    for (const screen of screens) {
      assert.ok(tour.includes(escapeText(screen.label)), code + ' ' + screen.id);
      assert.ok(screen.shots.length > 0);
      const panel = tour.split('id="panel-' + screen.id + '"')[1].split('</article>')[0];
      assert.equal((panel.match(/\sdata-shot=/g) || []).length, screen.shots.length);
      assert.equal((panel.match(/\sdata-select=/g) || []).length, screen.shots.length);
      for (const shot of screen.shots) {
        const localized = ['pos', 'louza-pos', 'dashboard', 'kiosk', 'service', 'table', 'sides', 'attract', 'item', 'cart', 'confirm', 'kds'].includes(shot.src);
        const asset = '/assets/tour/' + shot.src + (localized ? '-' + code : '') + '.webp';
        assert.ok(panel.includes('href="' + asset + '"') && panel.includes('src="' + asset + '"'), code + ' missing ' + asset);
        assert.ok(statSync(join(dist, asset)).size, 'empty capture ' + asset);
        assert.ok(panel.includes(escapeText(shot.caption)), code + ' missing caption ' + shot.src);
      }
    }
    assert.doesNotMatch(doc, /\/assets\/(?:video|env|shots)\/|<video\b/);
  }
});

test('the pickup simulation has the localized steps, restaurant choices and disclaimer', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { order } = locale(code);
    const demo = doc.match(/<section\b[^>]*\bid="online"[\s\S]*?<\/section>/)[0];
    assert.ok(demo.includes(escapeText(order.note)), code + ' simulation disclaimer');
    for (const key of ['brand', 'step', 'dish', 'qty', 'next', 'back']) {
      assert.match(demo, new RegExp('\\sdata-' + key + '(?:[=>\\s])'), key);
    }
    for (const brand of order.brands) {
      assert.ok(demo.includes(escapeText(brand.name)));
      assert.ok(demo.includes('data-brand="' + brand.id + '"'));
      const counter = demo.split('data-counter="' + brand.id + '"')[1].split('data-counter=')[0];
      assert.deepEqual([...counter.matchAll(/data-price="([\d.]+)"/g)].map(m => Number(m[1])), brand.items.map(i => i.price));
      for (const item of brand.items) assert.ok(counter.includes(escapeText(item.title)), item.title);
    }
    assert.equal((demo.match(/aria-current="step"/g) || []).length, 1);
    for (const step of order.steps) {
      assert.ok(demo.includes(escapeText(step.title)), step.title);
      assert.ok(demo.includes(escapeText(step.action)), step.action);
    }
    assert.match(demo, /aria-live="polite"|role="status"/);
    assert.doesNotMatch(demo, /<input\b[^>]*type="(?:email|tel|password|text)"/);
  }
});

test('the industry photos are compact, local, decorative and distinct from customer endorsements', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { business } = locale(code);
    assert.equal(business.items.length, 6);
    for (const { icon, title } of business.items) {
      const asset = '/assets/business/business-' + icon + '-720.webp';
      assert.ok(doc.includes(escapeText(title)), title);
      assert.ok(doc.includes(asset), asset);
      assert.ok(statSync(join(dist, asset)).size <= 60_000, asset + ' under 60 KB');
    }
    for (const [tag] of doc.matchAll(/<img\b[^>]*\/assets\/business\/[^>]*>/g)) {
      assert.match(tag, /alt=""/);
      assert.match(tag, /loading="lazy"/);
      assert.match(tag, /aria-hidden="true"/);
    }
    assert.ok(doc.includes(escapeText(business.note)), code + ' industry-example disclaimer');
  }
});

test('lead form preserves the existing endpoint, fields, localized messages and accessible status', () => {
  for (const [code, doc] of Object.entries(html)) {
    const forms = doc.match(/<form\b[\s\S]*?<\/form>/g);
    assert.equal(forms.length, 1);
    const [form] = forms;
    assert.match(form, /action="\/api\/lead"/);
    assert.match(form, /method="post"/);
    for (const name of ['name', 'business', 'phone', 'email', 'type', 'branches', 'notes', 'website', 'locale', 't0']) {
      assert.ok(form.includes('name="' + name + '"'), code + ' ' + name);
    }
    assert.match(form, /role="status"/);
    assert.match(form, /aria-live="polite"/);
    assert.ok(form.includes(escapeText(locale(code).contact.form.success)));
  }
});

function strings(node, path = '', out = []) {
  if (typeof node === 'string') out.push({ path, value: node });
  else if (Array.isArray(node)) node.forEach((value, index) => strings(value, `${path}[${index}]`, out));
  else if (node && typeof node === 'object') {
    for (const [key, value] of Object.entries(node)) strings(value, path ? `${path}.${key}` : key, out);
  }
  return out;
}

const FAKE_METRIC = [
  ['percentage figure', /\d+\s*%|%\s*\d+|٪/],
  ['plus-count figure', /\+\s*\d|\d\s*\+/],
  ['fake SLA', /99[.,]9|uptime|زمن التشغيل|זמינות של/i],
  ['customer count', /\d+\s*(customers|clients|restaurants|businesses|عميل|عملاء|مطعم|مطاعم|לקוחות|מסעדות|עסקים)/i],
  ['growth claim', /\d+\s*(x|×)|sales up|increase(d)? sales|زيادة المبيعات بنسبة|עלייה של/i],
];

test('no invented business metrics exist in any locale', () => {
  for (const code of LOCALES) {
    const hits = [];
    for (const { path, value } of strings(locale(code))) {
      if (/^contact\.form\.(phonePh|branchesOptions)/.test(path)) continue;
      for (const [label, expression] of FAKE_METRIC) {
        if (expression.test(value)) hits.push(`${label} @ ${path}: "${value}"`);
      }
    }
    assert.deepEqual(hits, [], code);
  }
  for (const [code, doc] of Object.entries(html)) assert.ok(!/100%/.test(doc), `${code} renders a fake completion metric`);
});

test('no testimonials, ratings or customer-logo proof is introduced', () => {
  const socialProof = [/<blockquote/i, /testimonial/i, /\bratings?\b|aggregateRating|reviewRating/i, /★|⭐/, /trusted by/i, /يثق بنا|قال عنّا|آراء العملاء|شعارات العملاء/, /סומכים עלינו|לקוחותינו אומרים|ביקורות/, /class="logo-wall|class="logos/i];
  for (const [code, doc] of Object.entries(html)) {
    for (const expression of socialProof) assert.doesNotMatch(doc, expression, `${code} ${expression}`);
  }
});
