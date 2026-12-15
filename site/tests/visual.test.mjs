// Tour and pickup rendering, with the same public proof and safety checks as the
// rest of the site. All media references must work from the static output.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { build } from '../scripts/build.mjs';
import { icon } from '../src/icons.mjs';

process.env.SITE_DIST = join(process.cwd(), '.test-dist-visual');
const { dist, pages } = build({ quiet: true });
const html = Object.fromEntries(pages.map(({locale, out}) => [locale.code, readFileSync(out, 'utf8')]));
const LOCALES = Object.keys(html);
const locale = (code) => pages.find(p => p.locale.code === code).locale;
const escapeText = text => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const sharedCaptures = new Set(['wide-pos', 'tables', 'ranked-items', 'shifts', 'reports', 'team-access', 'catalog', 'floor']);
const capture = (src, code) => '/assets/tour/' + src + (sharedCaptures.has(src) ? '' : '-' + code) + '.webp';
const galleryLink = (section, id) => [...section.matchAll(/<a\b[^>]*>/g)].some(([a]) =>
  a.includes('href="#showcase"') && a.includes('data-tab="' + id + '"'));
const css = readFileSync(new URL('../src/styles.css', import.meta.url), 'utf8');
const rules = [...css.matchAll(/([^{}]+)\{([^{}]*)\}/g)];

function assertZoomBadge(markup, label) {
  const badges = markup.match(/<span\b[^>]*\sclass="device-zoom"[^>]*>[\s\S]*?<\/span>/g) || [];
  assert.equal(badges.length, 1, label + ' should have one zoom icon');
  const [badge] = badges;
  assert.match(badge, /^<span\b[^>]*\saria-hidden="true"/);
  assert.match(badge, /<svg\b[^>]*>[\s\S]*?<(?:path|circle|line)\b[\s\S]*?<\/svg>/);
  assert.ok(badge.includes(icon('zoomIn')), label + ' should use the same zoom-in icon');
  assert.doesNotMatch(badge, /<(?:a|button|input|select|textarea)\b|\stabindex\b|\sfocusable="true"/i);
}

test('visible copy and accessible labels omit sample brand names while asset IDs stay internal', () => {
  for (const [code, doc] of Object.entries(html)) {
    const labels = [...doc.matchAll(/\s(?:alt|title|aria-label|placeholder)="([^"]+)"/g)].map(m => m[1]);
    const text = doc.replace(/<[^>]*>/g, ' ');
    const previous = /\b(?:Maps|Louza|Petal)\b|لوزة|بتلة|לוזה|פטל/;
    for (const value of [text, ...labels]) assert.doesNotMatch(value, previous, code + ' brand in copy or label');
  }
});

test('the header, shortcuts and footer still link to the corresponding gallery panels', () => {
  for (const [code, doc] of Object.entries(html)) {
    const hero = doc.match(/<section\b[^>]*\bid="top"[\s\S]*?<\/section>/)[0];
    assert.match(hero, /equipment-small\.webp 840w, [^"]+equipment\.webp 1536w/);
    for (const dest of ['online', 'showcase']) assert.ok(hero.includes('href="#' + dest + '"'));
    const header = doc.match(/<header\b[\s\S]*?<\/header>/)[0];
    assert.ok(galleryLink(header, 'dashboard'), code + ' dashboard navigation');
    const shortcuts = doc.match(/<nav\b[^>]*shortcuts[^>]*>[\s\S]*?<\/nav>/)[0];
    const footer = doc.slice(doc.indexOf('<footer'));
    for (const { id } of locale(code).screens) {
      assert.ok(galleryLink(shortcuts, id), code + ' shortcut for ' + id);
      assert.ok(galleryLink(footer, id), code + ' footer link for ' + id);
      assert.ok(doc.includes('data-screen="' + id + '"'));
      assert.ok(doc.includes('id="panel-' + id + '"'));
    }
    const login = doc.match(/<a\b[^>]*class="link-login"[^>]*>/)?.[0];
    assert.ok(login && login.includes('aria-label='), 'named login link');
    assert.ok(footer.includes('href="#business"') && footer.indexOf('href="#business"') < footer.indexOf('href="#features"'));
    assert.equal((doc.match(/<li\b[^>]*benefit-card/g) || []).length, 6);
  }
});

test('all five device previews are local buttons with one shared close control and localized titles', () => {
  const images = {
    dashboard: ['owner-week','dashboard','dashboard'],
    pos: ['wide-pos','maps-review','maps-accept','maps-prep','maps-done'],
    kds: ['kds','kds-accepted','kds-preparing','kds-ready'],
    kiosk: ['kiosk-empty','item','kiosk','kiosk-side','cart','confirm'],
    website: ['maps-menu','maps-pending','maps-preparing','maps-ready'],
  };
  for (const [code, doc] of Object.entries(html)) {
    const hero = doc.match(/<section\b[^>]*\bid="top"[\s\S]*?<\/section>/)[0];
    const start = hero.search(/<div\b[^>]*\sclass="(?:[^"]*\s)?studio(?:\s|")/);
    assert.ok(start >= 0, code + ' equipment display');
    let depth = 0, studio;
    for (const tag of hero.slice(start).matchAll(/<\/?div\b[^>]*>/g)) {
      depth += tag[0].startsWith('</') ? -1 : 1;
      if (!depth) { studio = hero.slice(start, start + tag.index); break; }
    }
    assert.ok(studio, code + ' equipment display closing tag');
    assert.doesNotMatch(studio, /<a\b[^>]*class="[^"]*\b(?:glass|device-zoom)\b|\sdata-tab=/);
    const previews = [...studio.matchAll(/<button\b[^>]*\sdata-device="([^"]+)"[^>]*>[\s\S]*?<\/button>/g)];
    assert.deepEqual(previews.map(m => m[1]).sort(), Object.keys(images).sort());
    assert.equal((studio.match(/\sid="device-controls"/g) || []).length, 1);
    const controls = studio.match(/<div\b[^>]*\sid="device-controls"[^>]*>[\s\S]*?data-device-close[\s\S]*?<\/div>/)?.[0];
    assert.ok(controls && /^<div\b[^>]*\shidden\b/.test(controls), code + ' controls hidden before expansion');
    const titles = [...controls.matchAll(/<span\b[^>]*\sdata-device-title="([^"]+)"[^>]*>[\s\S]*?<\/span>/g)];
    assert.deepEqual(titles.map(m => m[1]).sort(), Object.keys(images).sort());
    for (const [preview, id] of previews) {
      const classes = preview.match(/\sclass="([^"]+)"/)[1].split(/\s+/);
      assert.ok(classes.includes('glass') && classes.includes('glass-' + id));
      assert.match(preview, /^<button\b[^>]*\sdisabled\b/);
      assert.match(preview, /type="button"/);
      assert.match(preview, /aria-expanded="false"/);
      assert.match(preview, /aria-controls="device-controls"/);
      assert.match(preview, /(?:aria-label|alt)="[^"]+"/);
      assert.doesNotMatch(preview, /\s(?:href|data-tab)=/);
      assertZoomBadge(preview, code + ' hero ' + id);
      const frames = [...preview.matchAll(/<img src="([^"]+)"[^>]*alt="([^"]+)" data-tap="[^"]+"[^>]*>/g)];
      assert.deepEqual(frames.map(m => m[1]), images[id].map(key => capture(key, code)), code + ' sequence for ' + id);
      assert.equal(new Set(frames.map(m => m[2])).size, frames.length, code + ' distinct steps for ' + id);
      assert.ok(frames.slice(1).every(([tag]) => tag.includes('loading="lazy"') && tag.includes(' hidden')));
      assert.match(controls, /data-device-step/);
      if (id === 'dashboard') assert.doesNotMatch(preview, /fetchpriority="high"/);
      const { label } = locale(code).screens.find(s => s.id === id);
      assert.ok(titles.find(m => m[1] === id)[0].includes(escapeText(label)), code + ' device title for ' + id);
    }
    const closes = controls.match(/<button\b[^>]*\sdata-device-close\b[^>]*>[\s\S]*?<\/button>/g) || [];
    assert.equal(closes.length, 1);
    const [close] = closes;
    assert.match(close, /type="button"/);
    assert.ok(/aria-label="[^"]+"/.test(close) || close.replace(/<[^>]*>/g, '').trim(), code + ' accessible close label');
    assert.doesNotMatch(doc, /\sid="dashboard"|\sdata-report(?:-image)?=|\sdata-hero-choice=|\sdata-scene="dashboard"/);
    assert.doesNotMatch(doc, /class="(?:[^"]*\s)?owner(?:\s|")/);
    assert.match(studio, /class="[^"]*\bkitchen-flash\b/);
    assert.match(studio, /class="[^"]*\bpayment-flash\b/);
    assert.ok(studio.includes(escapeText(locale(code).owner.paid)), code + ' missing payment label');
  }
});

test('the dashboard stays angled behind the equipment and the selected device can expand', () => {
  const dashboard = rules.filter(([, selector]) => /\.glass-dashboard\b/.test(selector));
  assert.ok(dashboard.some(([,, body]) => /rotateY\s*\(/.test(body)), 'angled dashboard');
  assert.ok(rules.some(([, selector, body]) => /\.(?:studio|glass-dashboard)\b/.test(selector)
    && /\bperspective\s*[:(]/.test(body)), 'dashboard perspective');
  assert.ok(rules.some(([, selector, body]) => /(?:\.device-open\b|\[aria-expanded=["']?true["']?\])/.test(selector.replace(/:not\([^)]*\)/g, ''))
    && /(?:\.glass\b|\[data-device\b)/.test(selector)
    && /(?:width|transform|scale)\s*:/.test(body)), 'expanded device styling');
});

test('all five role cards pair localized stories and photos with their own gallery controls', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { screens, gallery } = locale(code);
    const tour = doc.match(/<section\b[^>]*\bid="showcase"[\s\S]*?<\/section>/)[0];
    const cards = [...tour.matchAll(/<article\b[^>]*\sdata-role-card="([^"]+)"[^>]*>[\s\S]*?<\/article>/g)];
    const dots = [...tour.matchAll(/<button\b[^>]*\sdata-role-dot="(\d+)"[^>]*>/g)];
    assert.deepEqual(cards.map(m => m[1]).sort(), ['dashboard', 'kds', 'kiosk', 'pos', 'website']);
    assert.equal(dots.length, cards.length);
    for (const [i, { id, label, story }] of screens.entries()) {
      const [card] = cards.find(m => m[1] === id);
      const asset = '/assets/tour/role-' + id + '.webp';
      const photo = card.match(/<img\b[^>]*>/g)?.find(tag => tag.includes('src="' + asset + '"'));
      assert.ok(photo && photo.includes('alt="' + escapeText(story.alt) + '"'), code + ' photo for ' + id);
      assert.ok(statSync(join(dist, asset)).size, asset);
      const display = { pos:'pos', dashboard:'owner-week', kiosk:'kiosk-empty', kds:'kds', website:'petal-menu' }[id];
      const frame = '/assets/tour/' + display + '-' + code + '.webp';
      assert.ok(card.includes('class="role-surface"><img src="' + frame + '"'), code + ' screen for ' + id);
      assert.ok(statSync(join(dist, frame)).size, frame);
      assert.match(card, /<button[^>]*data-role-zoom[^>]*aria-haspopup="dialog"[^>]*><span class="device-zoom"/);
      for (const text of [story.role, story.headline, story.benefit, story.summary, ...story.features]) {
        assert.ok(card.includes(escapeText(text)), code + ' ' + id + ' missing ' + text);
      }
      const explore = card.match(/<button\b[^>]*\sdata-explore\b[^>]*>[\s\S]*?<\/button>/)?.[0];
      assert.ok(explore?.includes('aria-controls="panel-' + id + '"') && explore.includes(escapeText(story.explore)));
      assert.ok(card.includes('data-neighbor="' + i + '"'), code + ' neighbor for ' + id);
      const [dot] = dots.find(m => Number(m[1]) === i);
      assert.ok(dot.includes('aria-label="' + escapeText(label) + '"') && dot.includes('aria-pressed="' + (i === 0) + '"'));
    }
    const steps = [...tour.matchAll(/<button\b[^>]*\sdata-role-step="(-?1)"[^>]*>/g)];
    for (const [direction, label] of [['-1', gallery.previous], ['1', gallery.next]]) {
      assert.ok(steps.some(([tag, step]) => step === direction && tag.includes('aria-label="' + escapeText(label) + '"')));
    }
    assert.match(tour, /<button\b[^>]*\sdata-to-roles\b/);
  }
});

test('role walkthroughs use ordered, localized captures with a single pause control', () => {
  const order = {
    pos: ['pos','maps-review','maps-accept','maps-prep','maps-done'],
    dashboard: ['owner-week','dashboard','dashboard'],
    kiosk: ['kiosk-empty','item','kiosk','kiosk-side','cart','confirm'],
    kds: ['kds','kds-accepted','kds-preparing','kds-ready'],
    website: ['petal-menu','petal-2-menu','petal-2-pending','petal-2-preparing','petal-2-ready'],
  };
  for (const [code, doc] of Object.entries(html)) {
    const { motion, screens } = locale(code);
    const controls = doc.match(/<button[^>]+data-animation="roles"[^>]*>/g);
    assert.equal(controls.length,1);
    assert.ok(controls[0].includes('data-play="'+escapeText(motion.play)+'"'));
    assert.ok(controls[0].includes('data-pause="'+escapeText(motion.pause)+'"'));
    for (const { id, story } of screens) {
      const card = doc.split('data-role-card="'+id+'"')[1].split('</article>')[0];
      const frames = [...card.matchAll(/<img src="([^"]+)"[^>]*data-tap="([\d.]+)% ([\d.]+)%"[^>]*>/g)];
      assert.deepEqual(frames.map(m=>m[1]),order[id].map(name=>'/assets/tour/'+name+'-'+code+'.webp'));
      assert.equal(story.actions.length,frames.length);
      frames.forEach(([tag,src,x,y],i) => {
        assert.ok(statSync(join(dist,src)).size && +x<=100 && +y<=100);
        assert.ok(tag.includes('alt="'+escapeText(story.actions[i])+'"') && tag.includes('loading="lazy"'));
        assert.equal(tag.includes(' hidden'),i>0);
      });
    }
  }
});

test('POS examples A and B have distinct scenes, captions, notes and matching localized images', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { screens, order } = locale(code);
    const examples = screens.find(s => s.id === 'pos').shots.slice(0, 2);
    const panel = doc.match(/<article\b[^>]*\bid="panel-pos"[\s\S]*?<\/article>/)[0];
    const choices = [...panel.matchAll(/<button\b[^>]*\sdata-select="(\d+)"[^>]*>[\s\S]*?<\/button>/g)];
    const notes = [...panel.matchAll(/<p\b[^>]*\sdata-pos-note="(\d+)"[^>]*>[\s\S]*?<\/p>/g)];
    const captures = [...panel.matchAll(/<a\b[^>]*\sdata-shot="(\d+)"[^>]*>[\s\S]*?<\/a>/g)];
    assert.deepEqual(examples.map(s => s.src), ['pos', 'louza-pos']);
    for (const key of ['caption', 'scene', 'note']) {
      assert.equal(new Set(examples.map(s => s[key].trim())).size, 2, code + ' distinct POS ' + key);
    }
    for (const [i, { src, caption, scene, note }] of examples.entries()) {
      const [button] = choices.find(m => Number(m[1]) === i);
      const [description] = notes.find(m => Number(m[1]) === i);
      const [link] = captures.find(m => Number(m[1]) === i);
      const asset = capture(src, code);
      assert.match(caption, i === 0 ? /\bA\b/ : /\bB\b/);
      assert.ok(button.includes(escapeText(caption)) && button.includes(escapeText(scene)), code + ' POS scene ' + i);
      assert.ok(button.includes('/assets/tour/' + order.brands[i].id + '-1.webp'), code + ' POS thumbnail ' + i);
      assert.ok(description.includes(escapeText(note)), code + ' POS note ' + i);
      assert.ok(link.includes('href="' + asset + '"') && link.includes('src="' + asset + '"'), code + ' POS image ' + i);
    }
    const [a, b] = examples.map(s => readFileSync(join(dist, capture(s.src, code))));
    assert.ok(!a.equals(b), code + ' POS A and B must show different captures');
  }
});

test('the dashboard gallery pairs all eight reports with the correct text, controls and full-size captures', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { shots } = locale(code).screens.find(s => s.id === 'dashboard');
    const panel = doc.match(/<article\b[^>]*\bid="panel-dashboard"[\s\S]*?<\/article>/)[0];
    assert.ok(panel.includes(escapeText(locale(code).owner.example)), code + ' dashboard sample-data notice');
    const controls = [...panel.matchAll(/<button\b[^>]*\sdata-select="(\d+)"[^>]*>[\s\S]*?<\/button>/g)];
    const links = [...panel.matchAll(/<a\b[^>]*\sdata-shot="(\d+)"[^>]*>[\s\S]*?<\/a>/g)];
    const details = [...panel.matchAll(/<(\w+)\b[^>]*\sdata-detail="(\d+)"[^>]*>[\s\S]*?<\/\1>/g)];
    assert.equal(shots.length, 8);
    assert.equal(new Set(shots.map(s => s.src)).size, shots.length);
    for (const group of [controls, links, details]) assert.equal(group.length, shots.length);
    for (const [i, { src, caption, detail }] of shots.entries()) {
      const url = capture(src, code);
      const [link, key] = links[i];
      assert.equal(key, String(i));
      assert.equal(controls[i][1], key);
      assert.equal(details[i][2], key);
      assert.ok(controls[i][0].includes(escapeText(caption)), code + ' label for ' + src);
      assert.ok(details[i][0].includes(escapeText(detail)), code + ' explanation for ' + src);
      assert.ok(link.includes('href="' + url + '"') && link.includes('src="' + url + '"'), code + ' report ' + src);
      assert.match(link, /loading="lazy"/);
    }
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
      const links = panel.match(/<a\b[^>]*\sdata-shot="[^"]+"[^>]*>[\s\S]*?<\/a>/g) || [];
      assert.equal(links.length, screen.shots.length);
      for (const [i, link] of links.entries()) assertZoomBadge(link, code + ' gallery ' + screen.id + ' ' + i);
      assert.equal((panel.match(/\sdata-select=/g) || []).length, screen.id === 'website' ? 6 : screen.shots.length);
      for (const shot of screen.shots) {
        const asset = capture(shot.src, code);
        assert.ok(panel.includes('href="' + asset + '"') && panel.includes('src="' + asset + '"'), code + ' missing ' + asset);
        assert.ok(statSync(join(dist, asset)).size, 'empty capture ' + asset);
        assert.ok(panel.includes(escapeText(shot.caption)), code + ' missing caption ' + shot.src);
      }
    }
    assert.doesNotMatch(doc, /\/assets\/(?:video|env|shots)\/|<video\b/);
  }
});

test('the phone, terminal and live register open previews independently of order actions', () => {
  for (const [code, doc] of Object.entries(html)) {
    const { gallery, motion } = locale(code);
    const demo = doc.match(/<section\b[^>]*\bid="online"[\s\S]*?<\/section>/)[0];
    const shop = doc.match(/<article\b[^>]*\bid="panel-website"[\s\S]*?<\/article>/)[0];
    for (const [section, types] of [[demo, ['desk', 'guest']], [shop, ['register']]]) {
      const buttons = [...section.matchAll(/<button\b[^>]*\sdata-preview="([^"]+)"[^>]*>[\s\S]*?<\/button>/g)];
      assert.deepEqual(buttons.map(m => m[1]).sort(), types);
      for (const [button, kind] of buttons) {
        const tag = button.slice(0, button.indexOf('>'));
        assert.match(tag, /\stype="button"/);
        assert.match(tag, /\saria-haspopup="dialog"/);
        const label = tag.match(/\saria-label="([^"]+)"/)?.[1];
        assert.ok([gallery.enlarge, motion.view].some(text => label?.includes(escapeText(text))), code + ' zoom label for ' + kind);
        if (kind === 'guest') assert.match(tag, /\bmobile-shell\b/);
        if (kind === 'desk') assert.match(tag, /\bterminal-shell\b/);
        assert.doesNotMatch(button, /\sdata-(?:accept|done)\b|<button\b[\s\S]*<button\b/);
        assertZoomBadge(button, code + ' preview ' + kind);
      }
    }
    const actions = [...shop.matchAll(/<button\b[^>]*\sdata-(accept|done)\b[^>]*>[\s\S]*?<\/button>/g)];
    assert.deepEqual(actions.map(m => m[1]).sort(), ['accept', 'done']);
    for (const [action] of actions) assert.doesNotMatch(action, /\sdata-preview=|\bdevice-zoom\b/);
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
    assert.match(demo, /class="journey-player"><button[^>]*data-animation="relay"/);
    assert.equal((demo.match(/class="relay-screen (?:guest|desk)-flow"/g) || []).length,2);
    const phone = ['louza-menu', 'louza-pending', 'louza-pending', 'louza-preparing', 'louza-ready'];
    const till = ['louza-pos', 'louza-review', 'louza-accept', 'louza-prep', 'louza-done'];
    assert.ok(demo.includes(capture('louza-2-menu',code)));
    assert.doesNotMatch(demo, /\/(?:maps-|petal-)/);
    const start = Number(demo.match(/data-start="(\d+)"/)[1]);
    assert.equal(locale(code).screens.find(s=>s.id==='website').shots[start].src,phone[0]);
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
      const asset = '/assets/business/business-' + icon + '-v2-720.webp';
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
