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
    assert.match(hero, /equipment-small\.webp 840w, [^"]+equipment\.webp 1536w/);
    for (const dest of ['online', 'showcase']) assert.ok(hero.includes('href="#' + dest + '"'));
    for (const src of ['wide-pos', 'kds-' + code, 'kiosk-' + code, 'maps-menu-' + code]) {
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
      assert.equal((panel.match(/\sdata-select=/g) || []).length, screen.id === 'website' ? 6 : screen.shots.length);
      for (const shot of screen.shots) {
        const localized = !['tables', 'reports', 'floor'].includes(shot.src);
        const asset = '/assets/tour/' + shot.src + (localized ? '-' + code : '') + '.webp';
        assert.ok(panel.includes('href="' + asset + '"') && panel.includes('src="' + asset + '"'), code + ' missing ' + asset);
        assert.ok(statSync(join(dist, asset)).size, 'empty capture ' + asset);
        assert.ok(panel.includes(escapeText(shot.caption)), code + ' missing caption ' + shot.src);
      }
    }
    assert.doesNotMatch(doc, /\/assets\/(?:video|env|shots)\/|<video\b/);
  }
});

test('each animated scene has its own localized control and five frames follow one pickup', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { motion } = locale(code);
    const hero = doc.match(/<section\b[^>]*\bid="top"[\s\S]*?<\/section>/)[0];
    const demo = doc.match(/<section\b[^>]*\bid="online"[\s\S]*?<\/section>/)[0];
    for (const [section, id] of [[hero, 'equipment'], [demo, 'relay']]) {
      const buttons = [...section.matchAll(/<button\b[^>]*data-animation="([^"]+)"[^>]*>/g)];
      assert.equal(buttons.length, 1);
      const [[button, key]] = buttons;
      assert.equal(key, id);
      assert.ok(button.includes('data-play="' + escapeText(motion.play) + '"'));
      assert.ok(button.includes('data-pause="' + escapeText(motion.pause) + '"'));
      assert.match(button, /aria-label="[^"]+"/);
    }
    assert.doesNotMatch(demo, /data-(?:brand|dish|qty)=/);
    assert.equal((demo.match(/aria-current="step"/g) || []).length, 1);
    assert.equal((demo.match(/\sdata-step=/g) || []).length, 5);
    const phone = ['maps-menu', 'maps-pending', 'maps-pending', 'maps-preparing', 'maps-ready'];
    const till = ['pos', 'maps-review', 'maps-accept', 'maps-prep', 'maps-done'];
    for (const [i, label] of motion.labels.entries()) {
      assert.ok(demo.includes('data-step="' + i + '"') && demo.includes(escapeText(label)));
      assert.ok(demo.includes('data-caption="' + i + '"') && demo.includes(escapeText(motion.captions[i])));
      const frames = [...demo.matchAll(/<img\b[^>]*data-frame="(\d+)"[^>]*>/g)].filter(m => Number(m[1]) === i);
      assert.deepEqual(frames.map(([img]) => img.match(/src="([^"]+)"/)[1]),
        [phone[i], till[i]].map(src => '/assets/tour/' + src + '-' + code + '.webp'));
      for (const [frame] of frames) assert.equal(/\shidden\b/.test(frame), i !== 0);
    }
    assert.match(demo, /href="#showcase"[^>]*data-tab="website"/);
  }
});

test('the website tour matches six dishes to all 18 status captures and preserves manual cashier approval', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { order, screens, motion } = locale(code);
    const shop = doc.match(/<article\b[^>]*\bid="panel-website"[\s\S]*?<\/article>/)[0];
    const dishes = order.brands.flatMap(brand => brand.items.map((dish, i) => ({
      ...dish, brand, key: brand.id + (i === 0 ? '' : '-' + (i + 1)),
    })));
    assert.equal(dishes.length, 6);
    const phases = ['menu', 'pending', 'preparing', 'ready'];
    const website = screens.find(s => s.id === 'website');
    assert.deepEqual(website.shots.map(s => s.src), phases.flatMap(state => dishes.map(d => d.key + '-' + state)));
    assert.ok(shop.includes(escapeText(order.note)), code + ' simulation disclaimer');
    assert.match(shop, /aria-live="polite"/);
    assert.equal((shop.match(/\sdata-tracking=/g) || []).length, 4);
    for (const direction of [-1, 1]) assert.ok(shop.includes('data-scroll="' + direction + '"'));
    for (const key of ['send', 'accept', 'done', 'retry']) {
      assert.ok(shop.includes('data-' + key) && shop.includes(escapeText(motion[key])), code + ' ' + key);
    }
    for (const [i, dish] of dishes.entries()) {
      const row = shop.split('data-line="' + i + '"')[1].split('data-line=')[0];
      assert.ok(row.includes(escapeText(dish.brand.name)) && row.includes(escapeText(dish.title)), dish.title);
      assert.ok(row.includes('₪' + dish.price), 'price for ' + dish.title);
    }
    const kiosk = screens.find(s => s.id === 'kiosk');
    for (const src of ['kiosk', 'pink-menu', 'table', 'pink-table', 'item', 'pink-item', 'cart', 'pink-cart']) {
      assert.ok(kiosk.shots.some(shot => shot.src === src), code + ' kiosk ' + src);
    }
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
