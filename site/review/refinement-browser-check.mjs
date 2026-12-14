// Optional local visual regression driver. No runtime dependency is added.
// node review/refinement-browser-check.mjs <Playwright package.json> <Chrome exe> <evidence directory> [base URL]
// All delivery is intercepted in-browser. Never sends a real lead.
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { mkdir, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { execFileSync } from 'node:child_process';

const [packagePath, chrome, out, base = 'http://localhost:8796'] = process.argv.slice(2);
assert.ok(packagePath && chrome && out, 'Playwright package, browser executable and evidence directory required');
assert.ok(/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(base), 'local-only driver');
const { chromium } = createRequire(packagePath)('playwright');
const browser = await chromium.launch({ headless: true, executablePath: chrome });
await mkdir(out, { recursive: true });
const report = {
  head: execFileSync('git', ['rev-parse', 'HEAD'], {encoding: 'utf8'}).trim(),
  browser: browser.version(), matrix: [], fallbacks: [], journeys: [], screenshots: [], mockedLeads: 0,
};
const errors = [];
async function visit(lang, width, height, javaScriptEnabled = true) {
  const page = await browser.newPage({viewport: {width, height}, javaScriptEnabled, reducedMotion: 'reduce'});
  page.setDefaultTimeout(4500);
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
  await page.route('**/*', route => {
    const req = route.request();
    const url = new URL(req.url());
    if (url.origin === base && req.method() === 'GET') return route.continue();
    if (url.origin === base && url.pathname === '/api/lead' && req.method() === 'POST') {
      report.mockedLeads++;
      return route.fulfill({status:200, contentType:'application/json', body:'{"ok":true}'});
    }
    errors.push(req.method() + ' ' + url.pathname);
    return route.abort();
  });
  await page.goto(base + (lang === 'ar' ? '/' : '/' + lang));
  await page.evaluate(() => document.fonts.ready);
  return page;
}

async function geometry(p, label) {
  const problems = await p.evaluate(() => {
    const items = [];
    if (document.documentElement.scrollWidth > innerWidth + 1) items.push('document');
    const test = '.brand,.locale-picker,.header-actions .btn,.nav-toggle,.main-nav a,.intro-actions a,.glass,.shortcuts a,.brands button,.phone-frame,.screen-picker button,.screen-copy,.capture,.bcard,.lead-form,.foot-col';
    for (const el of document.querySelectorAll(test)) {
      const r = el.getBoundingClientRect();
      if (!r.width || !r.height) continue;
      if (r.left < -1 || r.right > innerWidth + 1) items.push([el.className, r.left, r.right]);
    }
    return items;
  });
  assert.deepEqual(problems, [], label);
}

async function save(p, name, target) {
  if (target) await p.locator(target).first().evaluate(el => el.scrollIntoView());
  await p.waitForTimeout(120);
  await p.screenshot({path:join(out,name+'.png')});
  report.screenshots.push(name);
}

async function interactions(p, lang, width) {
  const click = sel => p.locator(sel).click();
  const current = '.counter:visible ';
  const next = () => click(current + '[data-next]');
  const label = lang + '-' + width;
  if (width < 700) {
    await click('.nav-toggle');
    await p.keyboard.press('Escape');
    assert.ok(await p.locator('.nav-toggle').evaluate(el => el === document.activeElement));
  } else {
    await click('.locale-picker summary');
    await p.keyboard.press('Escape');
    assert.ok(!(await p.locator('.locale-picker').evaluate(el => el.open)));
  }
  await click('.intro-actions [href="#online"]');
  for (const brand of ['maps','louza','petal']) {
    const name = label + '-' + brand;
    await click(`[data-brand="${brand}"]`);
    await click('[data-open-store]');
    assert.ok((await p.locator('.viewer-canvas img').getAttribute('src')).endsWith('/'+brand+'-site.webp'));
    await p.keyboard.press('Escape');
    assert.ok(!(await p.locator('#viewer').isVisible()));
    await next();
    await click(current + '[data-dish="1"]');
    await click(current + '[data-qty="1"]');
    const expected = await p.locator(current + '[data-dish="1"]').evaluate(b => ({
      title:b.querySelector('.dish-name').textContent, total:'₪'+Number(b.dataset.price)*2,
    }));
    if (lang === 'ar' && brand === 'louza') await save(p,name+'-choose',width < 700 ? '.demo-stage' : '.brands');
    await next();
    await click('[data-back]');
    for (const step of [2,3,4,5]) {
      await next();
      assert.equal(await p.locator('.demo-stage').getAttribute('data-phase'), String(step));
      assert.equal(await p.locator(current+'[data-title]').textContent(), expected.title);
      assert.equal(await p.locator(current+'.ticket [data-count]').textContent(),'2');
      if (step !== 4) assert.equal(await p.locator(current+'[data-total]').textContent(), expected.total);
      if (step > 2) assert.ok((await p.locator(current+'.ticket-ref:visible').textContent()).includes('#024'));
      if (lang === 'ar' && brand === 'louza') await save(p,name+'-'+step,width < 700 ? '.demo-stage' : '.brands');
    }
    assert.ok(await p.locator('[data-book]').isVisible());
    await next();
    assert.equal(await p.locator('.demo-stage').getAttribute('data-phase'), '0');
    report.journeys.push(name);
  }
  assert.equal(report.mockedLeads,0);
  for (const group of ['pos','dashboard','kiosk','kds','website']) {
    await click(`.shortcuts [data-tab="${group}"]`);
    const panel = '#panel-'+group;
    const n = await p.locator(panel+' [data-select]').count();
    assert.ok(n > 0 && await p.locator(panel).isVisible());
    const shot = p.locator(panel+' [data-shot]:visible');
    for (let i = 0; i < n; i++) {
      await click(panel + ` [data-select="${i}"]`);
      await shot.locator('img').evaluate(img => { img.loading='eager'; return img.decode(); });
      assert.equal(await shot.getAttribute('data-shot'), String(i));
      await geometry(p,label+'-'+group+'-'+i);
    }
    await click(panel+' [data-select="0"]');
    if (width > 860 && ['kiosk','website'].includes(group)) {
      await click(panel+' [data-offset="1"]');
      assert.equal(await shot.getAttribute('data-shot'),'1');
      await click(panel+' [data-offset="-1"]');
    }
    if (lang === 'ar') {
      if (group === 'kiosk') await click(panel + ' [data-select="3"]');
      await save(p,label+'-'+group,'.screen-picker');
      await click(panel+' [data-select="0"]');
    }
    await shot.click();
    await p.locator('.viewer-canvas img').evaluate(el=>el.decode());
    assert.ok(await p.locator('#viewer').isVisible());
    await click('[data-zoom]');
    assert.equal(await p.locator('[data-zoom]').getAttribute('aria-pressed'),'true');
    await click('[data-zoom]');
    await p.keyboard.press(lang === 'en' ? 'ArrowRight' : 'ArrowLeft');
    assert.equal(await p.locator('[data-position]').textContent(), (n === 1 ? 1 : 2)+' / '+n);
    await p.keyboard.press('Escape');
    assert.ok(!(await p.locator('#viewer').isVisible()));
  }
  for (const [hash,selector] of [['product-dashboard','#panel-dashboard'],['showcase-kds','#panel-kds'],['story','#panel-pos [data-shot="2"]']]) {
    await p.goto(base + (lang === 'ar' ? '/' : '/' + lang) + '#'+ hash);
    await p.locator(selector).waitFor({state:'visible'});
  }
  await click('[data-brand="maps"]');
  await click('.counter:visible [data-try="1"]');
  assert.equal(await p.locator('.counter:visible [data-dish="1"]').getAttribute('aria-pressed'),'true');
  await click('.faq summary >> nth=0');
  assert.ok(await p.locator('.faq details[open] p').isVisible());
}

try {
  for (const lang of ['ar','en','he']) {
    for (const [w,h] of [[320,640],[390,844],[700,780],[820,1024],[861,720],[1121,720],[1280,800],[1440,1000]]) {
      const p = await visit(lang,w,h);
      const id = lang+'-'+w;
      await geometry(p,id);
      if ([390,1440].includes(w)) {
        await save(p,id+'-home');
        await interactions(p,lang,w);
      }
      report.matrix.push(id);
      await p.close();
    }
    for (const w of [320,1280]) {
      const p = await visit(lang,w,820,false);
      await geometry(p,'fallback-'+lang+'-'+w);
      assert.ok(!(await p.locator('.lead-form').isVisible()));
      assert.ok(await p.locator('#contact a[href^="mailto:"]').first().isVisible());
      assert.equal(await p.locator('.screen-panel:visible').count(),5);
      report.fallbacks.push(lang+'-'+w);
      await p.close();
    }
  }
  assert.equal(report.mockedLeads,0);
  const p = await visit('ar',390,844);
  await p.locator('#lead-form button[type="submit"]').click();
  assert.equal(report.mockedLeads, 0);
  assert.ok(await p.locator('#lead-form .field.is-invalid').count());
  await p.locator('#f-name').fill('Local Design Test');
  await p.locator('#f-business').fill('Test Restaurant');
  await p.locator('#f-phone').fill('0000000000');
  await p.locator('#f-email').fill('design-test@example.invalid');
  for (const s of await p.locator('#lead-form select').all()) await s.selectOption({index:1});
  const consent = p.locator('#lead-form input[type="checkbox"]');
  if (await consent.count()) await consent.check();
  await p.locator('#lead-form').evaluate(form => { form.requestSubmit(); form.requestSubmit(); });
  await p.locator('.form-status.is-success').waitFor();
  await p.locator('#lead-form').evaluate(form => form.requestSubmit());
  assert.equal(report.mockedLeads,1);
  assert.ok(await p.locator('#lead-form button[type="submit"]').isDisabled());
  assert.deepEqual(errors,[]);
  console.log('PASS',report.matrix.length,'viewports,',report.fallbacks.length,'without JS,',report.journeys.length,'orders, one intercepted lead.');
} finally {
  await browser.close();
  await writeFile(join(out,'report.json'), JSON.stringify({...report, errors},null,2));
}
