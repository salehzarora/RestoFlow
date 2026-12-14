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
  browser: browser.version(), matrix: [], previews: [], devices: [], fallbacks: [], journeys: [], screenshots: [], mockedLeads: 0,
};
const errors = [];
async function visit(lang, width, height, javaScriptEnabled = true) {
  const page = await browser.newPage({viewport: {width, height}, javaScriptEnabled, hasTouch: width === 390, reducedMotion: 'reduce'});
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
    const test = '.brand,.locale-picker,.studio .animation-toggle,[data-device-close],.report-details,.header-actions .btn,.nav-toggle,.main-nav a,.intro-actions a,.glass,.device-zoom,.shortcuts a,.linked-devices,.guest-display,.cash-register,.phase-actions button,.branch-display,.screen-picker button,.screen-copy,.capture,.bcard,.lead-form,.foot-col';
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
  // All screens, including the angled dashboard, share one equipment view.
  await p.locator('.studio .glass img').evaluateAll(imgs => Promise.all(imgs.map(el => el.decode())));
  assert.equal(await p.locator('.studio .glass:visible').count(),5);
  assert.equal(await p.locator('section#dashboard,[data-hero-choice]').count(),0);
  const overlap = await p.evaluate(() => {
    const box = id => document.querySelector('.glass-' + id).getBoundingClientRect();
    const d = box('dashboard');
    return ['kiosk','kds'].every(id => {
      const f = box(id);
      return d.top < f.top && d.bottom > f.top && d.right > f.left && d.left < f.right;
    });
  });
  assert.ok(overlap,label + ' dashboard should sit behind both displays');
  // Capture the actual position immediately before activation. Focus changes
  // must never change scroll, hash or the selected gallery tab.
  const position = () => p.evaluate(() => [location.href, scrollX, scrollY,
    document.querySelector('[data-screen][aria-pressed="true"]').dataset.screen]);
  const close = p.locator('[data-device-close]');
  const cues = p.locator('.studio .device-zoom:visible');
  assert.equal(await cues.count(),5);
  // Reduced motion keeps the zoom affordance visible without pulsing.
  assert.ok(await cues.evaluateAll(els => els.every(el =>
    getComputedStyle(el,'::after').animationName === 'none' &&
    getComputedStyle(el.querySelector('svg')).animationName === 'none')));
  for (const id of ['dashboard','pos','kiosk','kds','website']) {
    const hero = p.locator('.glass-' + id);
    const before = await position();
    const initial = await hero.boundingBox();
    const checkClosed = async () => {
      assert.equal(await hero.getAttribute('aria-expanded'),'false');
      assert.ok(!(await close.isVisible()));
      assert.ok(await hero.evaluate(el => el === document.activeElement));
      assert.deepEqual(await position(),before);
      assert.equal(await p.locator('.glass[inert]').count(),0);
      assert.equal(await cues.count(),5);
      const returned = await hero.boundingBox();
      for (const key of ['x','y','width','height']) {
        assert.ok(Math.abs(returned[key] - initial[key]) < 1, label+' '+id+' returned '+key);
      }
    };
    const cue = hero.locator('.device-zoom');
    const size = await cue.boundingBox();
    assert.ok(size.width >= 24 && size.height >= 24, label+' '+id+' magnifier size');
    if (width === 390) await cue.tap();
    else await cue.click();
    assert.equal(await cues.count(),0);
    assert.deepEqual(await position(),before);
    assert.equal(await hero.getAttribute('aria-expanded'),'true');
    assert.equal(await p.locator('[data-device-title]:visible').getAttribute('data-device-title'),id);
    assert.ok(await close.isVisible());
    const expanded = await hero.boundingBox();
    assert.ok(expanded.width > initial.width * 1.35);
    assert.equal(await p.locator('.glass[inert]').count(),4);
    assert.ok(await close.evaluate(el => el === document.activeElement));
    await geometry(p,label+'-expanded-'+id);
    if (lang === 'ar') await save(p,label+'-expanded-'+id);
    await close.click();
    await checkClosed();
    await p.keyboard.press('Enter');
    assert.ok(await close.isVisible());
    await p.keyboard.press('Escape');
    await checkClosed();
    await hero.click();
    await hero.click();
    await checkClosed();
    report.devices.push(label+'-'+id);
  }
  const copy = await p.evaluate(() => [document.body.textContent,...Array.from(document.querySelectorAll('[alt],[aria-label],[title]'),el=>[el.getAttribute('alt'),el.getAttribute('aria-label'),el.title].join(' '))].join(' '));
  assert.doesNotMatch(copy,/maps burger|louza|petal|لوزة|مابس|بتلة|פטל|לוזה/i);
  async function inspect(trigger, image, name, action) {
    const button = p.locator(trigger);
    const mark = button.locator('.device-zoom');
    await mark.evaluate(el => el.scrollIntoView({block:'center',behavior:'instant'}));
    const before = await position();
    const path = image ? await p.locator(image).evaluate(el => el.src) : null;
    if (width === 390) await mark.tap();
    else await mark.click();
    await p.locator('#viewer').waitFor({state:'visible'});
    assert.deepEqual(await position(),before,name+' opened in place');
    assert.equal(await p.locator(':is(.tour,.relay) .device-zoom:visible').count(),0);
    if (path) {
      const photo = p.locator('.viewer-canvas > img');
      await photo.evaluate(el => el.decode());
      assert.equal(await photo.evaluate(el => el.src),path,name+' image matches');
      if (width === 390 && await photo.evaluate(el => el.naturalWidth > el.naturalHeight)) {
        const canvas = p.locator('.viewer-canvas');
        assert.ok(await canvas.evaluate(el=>el.scrollWidth > el.clientWidth*1.5));
        await canvas.evaluate(el=>el.scrollLeft = 30);
        assert.equal(await canvas.evaluate(el=>el.scrollLeft),30);
        await click('[data-fit-view]');
        assert.ok((await photo.boundingBox()).width <= width);
        await click('[data-fit-view]');
      }
    } else {
      assert.equal(await p.locator('#viewer .cash-register').count(),1);
    }
    if (action) await action();
    if (lang === 'ar' && ['desk-2','guest-3','shop-menu','shop-register','shop-ready','side'].includes(name))
      await save(p,label+'-zoom-'+name);
    if (name === 'guest-3') await p.keyboard.press('Escape');
    else if (name === 'shop-ready') await click('.viewer-canvas > img');
    else await click('[data-close]');
    await p.locator('#viewer').waitFor({state:'hidden'});
    if (!image) await p.locator('.register-slot .cash-register').waitFor();
    assert.deepEqual(await position(),before,name+' returned in place');
    assert.ok(await mark.isVisible());
    report.previews.push(label+'-'+name);
  }
  await click('.intro-actions [href="#online"]');
  assert.equal(await p.locator('#online [data-brand]').count(),0);
  for (let i = 0; i < 5; i++) {
    await click(`[data-step="${i}"]`);
    assert.equal(await p.locator('.relay').getAttribute('data-phase'),String(i));
    assert.equal(await p.locator('[data-frame]:visible').count(),2);
    await p.locator('[data-frame]:visible').evaluateAll(imgs=>Promise.all(imgs.map(el=>el.decode())));
    for (const device of ['guest','desk']) {
      const sel = '[data-preview="'+device+'"]';
      await inspect(sel,sel+' [data-frame]:visible',device+'-'+i);
      assert.equal(await p.locator('.relay').getAttribute('data-phase'), String(i));
    }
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
    if (i===2) {
      await inspect(panel+' [data-shot]:visible',panel+' [data-shot]:visible img','shop-menu');
      await inspect('[data-preview="register"]',null,'shop-empty');
    }
    if (lang==='ar' && i===2) await save(p,label+'-swipe','.shop-layout');
    for (const [j,btn] of ['send','accept','done'].entries()) {
      if (i===2 && j===1) {
        await inspect('[data-preview="register"]',null,'shop-register',() => click('[data-accept]'));
      } else await click('[data-'+btn+']');
      assert.equal(await current(), String(i+(j+1)*6));
      assert.equal(await p.locator('.order-row:visible').getAttribute('data-line'),String(i));
      assert.equal(await p.locator('.order-row:visible b').textContent(),'₪'+[40,35,34,29,28,25][i]);
      await shot.locator('img').evaluate(el=>el.decode());
      await geometry(p,label+'-order-'+i+'-'+j);
      if (lang==='ar' && i===2) await save(p,label+'-'+btn,'.shop-layout');
    }
    if (i===2) {
      await inspect(panel+' [data-shot]:visible',panel+' [data-shot]:visible img','shop-ready');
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
      assert.ok(p.url().endsWith('#showcase'));
      assert.equal(await p.locator('#panel-dashboard [data-detail]').count(),8);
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
      if (group === 'dashboard') {
        assert.equal(await p.locator('#panel-dashboard [data-detail]:visible').getAttribute('data-detail'),String(i));
        if (lang === 'ar' && [0,2,3,5].includes(i)) await save(p,label+'-dashboard-'+i,'.screen-picker');
      }
      if (group==='kiosk' && lang==='ar' && [0,1,3].includes(i)) await save(p,label+'-kiosk-'+i,'.screen-picker');
    }
    await click(panel+' [data-select="0"]');
    if (width>860 && group==='kiosk') {
      await click(panel+' [data-offset="1"]');
      assert.equal(await shot.getAttribute('data-shot'),'1');
      await click(panel+' [data-offset="1"]');
      assert.equal(await shot.getAttribute('data-shot'),'0');
    }
    if (width>860 && group==='kiosk') {
      await inspect('[data-side-zoom]:visible >> nth=0','.side-preview:visible img >> nth=0','side');
    }
    await inspect(panel+' [data-shot]:visible',panel+' [data-shot]:visible img','gallery-'+group);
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
  for (const [hash,selector] of [['dashboard','#panel-dashboard'],['product-dashboard','#panel-dashboard'],['showcase-kds','#panel-kds'],['story','#panel-pos [data-shot="2"]']]) {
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
      assert.equal(await p.locator('.device-zoom:visible').count(),0);
      assert.ok(!(await p.locator('.lead-form').isVisible()));
      assert.ok(await p.locator('#contact a[href^="mailto:"]').first().isVisible());
      assert.equal(await p.locator('.screen-panel:visible').count(),5);
      assert.equal(await p.locator('#panel-dashboard [data-detail]:visible').count(),8);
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
  console.log('PASS',report.matrix.length,'viewports,',report.devices.length,'device previews,',report.previews.length,'new zoom paths,',report.fallbacks.length,'without JS,',report.journeys.length,'orders, one intercepted lead.');
} finally {
  await browser.close();
  await writeFile(join(out,'report.json'), JSON.stringify({...report, errors},null,2));
}
