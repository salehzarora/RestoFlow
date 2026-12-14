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
    const test = '.brand,.locale-picker,.hero-tools button,.laptop,[data-report],[data-report-image],.header-actions .btn,.nav-toggle,.main-nav a,.intro-actions a,.glass,.shortcuts a,.linked-devices,.guest-display,.cash-register,.phase-actions button,.branch-display,.screen-picker button,.screen-copy,.capture,.bcard,.lead-form,.foot-col';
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
  const label = lang+'-'+width;
  if (width < 700) {
    await click('.nav-toggle');
    await p.keyboard.press('Escape');
    assert.ok(await p.locator('.nav-toggle').evaluate(el => el === document.activeElement));
  } else {
    await click('.locale-picker summary');
    await p.keyboard.press('Escape');
    assert.ok(!(await p.locator('.locale-picker').evaluate(el => el.open)));
  }
  // Product overview has the same two views even with auto-rotation disabled.
  await click('[data-hero-choice="dashboard"]');
  assert.equal(await p.locator('.dashboard-scene').isVisible(),true);
  await p.locator('.dashboard-scene img').evaluate(el => el.decode());
  await geometry(p,label+'-laptop');
  if (lang === 'ar') await save(p,label+'-laptop');
  await click('.dashboard-scene');
  assert.ok(p.url().endsWith('#dashboard'));
  const reports = p.locator('[data-report]');
  const active = p.locator('[data-report-image]:visible');
  assert.equal(await reports.count(),8);
  for (let i = 0; i < await reports.count(); i++) {
    await reports.nth(i).click();
    assert.equal(await reports.nth(i).getAttribute('aria-pressed'),'true');
    assert.equal(await active.getAttribute('data-report-image'),String(i));
    await active.locator('img').evaluate(el => el.decode());
    await geometry(p,label+'-dashboard-'+i);
    if (lang === 'ar' && [0,2,3,5].includes(i)) await save(p,label+'-dashboard-'+i,'#dashboard');
  }
  await active.click();
  assert.equal(await p.locator('[data-position]').textContent(),'8 / 8');
  await click('[data-move="1"]');
  await p.keyboard.press('Escape');
  await p.locator('[data-report-image="0"]').waitFor({state:'visible'});
  assert.ok(await p.locator('#panel-pos').isVisible());
  await click('[data-hero-choice="equipment"]');
  const copy = await p.evaluate(() => [document.body.textContent,...Array.from(document.querySelectorAll('[alt],[aria-label],[title]'),el=>[el.getAttribute('alt'),el.getAttribute('aria-label'),el.title].join(' '))].join(' '));
  assert.doesNotMatch(copy,/maps burger|louza|petal|لوزة|مابس|بتلة|פטל|לוזה/i);
  await click('.intro-actions [href="#online"]');
  assert.equal(await p.locator('#online [data-brand]').count(),0);
  for (let i = 0; i < 5; i++) {
    await click(`[data-step="${i}"]`);
    assert.equal(await p.locator('.relay').getAttribute('data-phase'),String(i));
    assert.equal(await p.locator('[data-frame]:visible').count(),2);
    await p.locator('[data-frame]:visible').evaluateAll(imgs=>Promise.all(imgs.map(el=>el.decode())));
    if (lang === 'ar' && [1,3].includes(i)) await save(p,label+'-relay-'+i,'.relay');
  }
  await click('.phase-description a');
  const panel = '#panel-website';
  const shot = p.locator(panel+' [data-shot]:visible');
  const current = () => shot.getAttribute('data-shot');
  const forward = lang === 'en' ? 'ArrowRight' : 'ArrowLeft';
  await click('[data-scroll="1"]');
  assert.equal(await current(),'1');
  await click('[data-scroll="-1"]');
  assert.equal(await current(),'0');
  await click('[data-menu-slide="1"]');
  assert.equal(await current(),'1');
  await click('[data-menu-slide="-1"]');
  assert.equal(await current(),'0');
  await shot.focus();
  await p.keyboard.press(forward);
  assert.equal(await current(),'1');
  await shot.evaluate(el => el.scrollIntoView({block:'center'}));
  const box = await shot.boundingBox();
  const x = box.x + box.width/2;
  const sign = lang === 'en' ? -1 : 1;
  await p.mouse.move(x,box.y+80);
  await p.mouse.down();
  await p.mouse.move(x + sign*52,box.y+80,{steps:4});
  await p.mouse.up();
  assert.equal(await current(),'2');
  assert.equal(await p.locator('#viewer').isVisible(),false);
  for(let i=0;i<6;i++) {
    await click(panel+` [data-select="${i}"]`);
    assert.equal(await current(),String(i));
    await shot.locator('img').evaluate(el => el.decode());
    if (lang==='ar' && i===2) await save(p,label+'-swipe','.shop-layout');
    for (const [j,btn] of ['send','accept','done'].entries()) {
      await click(`[data-${btn}]`);
      assert.equal(await current(), String(i+(j+1)*6));
      assert.equal(await p.locator('.order-row:visible').getAttribute('data-line'),String(i));
      assert.equal(await p.locator('.order-row:visible b').textContent(),'₪'+[40,35,34,29,28,25][i]);
      await shot.locator('img').evaluate(el=>el.decode());
      await geometry(p,label+'-order-'+i+'-'+j);
      if (lang==='ar' && i===2) await save(p,label+'-'+btn,'.shop-layout');
    }
    if (i===2) {
      await click(panel+' [data-enlarge]');
      await p.keyboard.press(forward);
      assert.equal(await p.locator('[data-position]').textContent(),'1 / 1');
      await p.keyboard.press('Escape');
      assert.equal(await current(),'20');
    }
    await click('[data-retry]');
    report.journeys.push(label+'-'+i);
  }
  assert.equal(report.mockedLeads,0);
  for (const group of ['pos','dashboard','kiosk','kds','website']) {
    await click(`.shortcuts [data-tab="${group}"]`);
    if (group === 'dashboard') {
      assert.ok(p.url().endsWith('#dashboard'));
      await click('[data-screen="dashboard"]');
    }
    const panel = '#panel-'+group;
    const n = await p.locator(panel+' [data-select]').count();
    assert.ok(n > 0 && await p.locator(panel).isVisible());
    const shot = p.locator(panel+' [data-shot]:visible');
    for (let i = 0; i < n; i++) {
      const select = j => click(panel + ` [data-select="${j}"]`);
      if(group==='kiosk' && i>1) await select([3,5,7,10].includes(i) ? 1 : 0);
      await select(i);
      await shot.locator('img').evaluate(img => { img.loading='eager'; return img.decode(); });
      assert.equal(await shot.getAttribute('data-shot'), String(i));
      await geometry(p,label+'-'+group+'-'+i);
      if (group==='kiosk' && lang==='ar' && [0,1,3].includes(i)) await save(p,label+'-kiosk-'+i,'.screen-picker');
    }
    await click(panel+' [data-select="0"]');
    if (width>860 && group==='kiosk') {
      await click(panel+' [data-offset="1"]');
      assert.equal(await shot.getAttribute('data-shot'),'1');
      await click(panel+' [data-offset="1"]');
      assert.equal(await shot.getAttribute('data-shot'),'0');
    }
    await shot.click();
    await p.locator('.viewer-canvas img').evaluate(el=>el.decode());
    assert.ok(await p.locator('#viewer').isVisible());
    await click('[data-zoom]');
    assert.equal(await p.locator('[data-zoom]').getAttribute('aria-pressed'),'true');
    await click('[data-zoom]');
    await p.keyboard.press(forward);
    assert.equal(await p.locator('[data-position]').textContent(),'2 / '+n);
    await p.keyboard.press('Escape');
    assert.ok(!(await p.locator('#viewer').isVisible()));
  }
  if (lang === 'ar') await save(p,label+'-sectors','#business');
  for (const [hash,selector] of [['product-dashboard','#panel-dashboard'],['showcase-kds','#panel-kds'],['story','#panel-pos [data-shot="2"]']]) {
    await p.goto(base + (lang === 'ar' ? '/' : '/' + lang) + '#'+ hash);
    await p.locator(selector).waitFor({state:'visible'});
  }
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
      assert.equal(await p.locator('.report-option p:visible').count(),8);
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
