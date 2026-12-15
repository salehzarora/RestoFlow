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
  browser: browser.version(), matrix: [], roles: [], roleZoom: [], actions: [], liveJourneys: [], swipes: [], heroPlayback: [], playingZoom: [], previews: [], devices: [], fallbacks: [], journeys: [], screenshots: [], mockedLeads: 0,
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
    const test = '.brand,.locale-picker,.studio .animation-toggle,[data-device-close],.report-details,.header-actions .btn,.nav-toggle,.main-nav a,.intro-actions a,.glass,.device-zoom,.shortcuts a,.linked-devices,.guest-display,.cash-register,.phase-actions button,.branch-display,.screen-picker button,.role-story,.role-story .role-cta,[data-role-step],.screen-copy,.capture,.bcard,.lead-form,.foot-col';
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

async function liveJourney(p,lang) {
  const stage = p.locator('.relay');
  const viewer = p.locator('#viewer');
  const control = p.locator('[data-animation=relay]');
  const expanded = viewer.locator('.viewer-film');
  const canvas = viewer.locator('.viewer-canvas');
  await stage.evaluate(el=>el.scrollIntoView({block:'center',behavior:'instant'}));
  await stage.locator('[data-step="0"]').tap();
  await stage.locator('[data-frame],.swiping').evaluateAll(imgs=>Promise.all(imgs.map(el=>el.decode())));
  const position = () => p.evaluate(()=>[scrollY,location.href]);
  const initial = await position();
  for (const device of ['guest','desk']) {
    const button = stage.locator('[data-preview="'+device+'"]');
    const check = async () => {
      const phase = await stage.getAttribute('data-phase');
      assert.equal(await expanded.getAttribute('data-phase'),phase);
      const screen = expanded.locator('[data-frame]:not([hidden])');
      assert.equal(await screen.getAttribute('src'),await button.locator('[data-frame]:not([hidden])').getAttribute('src'));
      assert.equal(await viewer.locator('.journey-player span').textContent(),await stage.locator('[aria-current=step]').getAttribute('data-label'));
      assert.equal(await viewer.locator('.journey-player bdi').textContent(),(Number(phase)+1)+' / 5');
      assert.equal(await stage.locator('[data-frame]:not([hidden])').count(),2);
      return phase;
    };
    await button.locator('.device-zoom').tap();
    await viewer.waitFor();
    assert.equal(await control.getAttribute('data-paused'),'yes');
    assert.equal(await viewer.locator('[data-animation=relay]').count(),1);
    assert.ok(await control.evaluate(el=>el.getBoundingClientRect().height>=44));
    const start = await check();
    await control.tap();
    await p.waitForSelector('.viewer-film[data-phase="'+((+start+1)%5)+'"]',{timeout:6200});
    await control.tap();
    const current = await check();
    assert.equal(await control.getAttribute('data-paused'),'yes');
    if (device==='guest') {
      await p.waitForTimeout(3950);
      assert.equal(await check(),current);
    } else {
      const pan = await canvas.evaluate(el=>{el.dispatchEvent(new PointerEvent('pointerdown'));el.scrollLeft=68;return el.scrollLeft;});
      assert.ok(pan>0);
      await control.tap();
      await p.waitForSelector('.viewer-film[data-phase="'+((+current+1)%5)+'"]',{timeout:6200});
      await check();
      assert.equal(await canvas.evaluate(el=>el.scrollLeft),pan);
      assert.equal(await p.locator('.screen-map img').evaluate(img=>img.src),await expanded.locator('[data-frame]:not([hidden])').evaluate(img=>img.src));
    }
    const step = await check();
    await viewer.locator('[data-close]').tap();
    await viewer.waitFor({state:'hidden'});
    assert.equal(await stage.getAttribute('data-phase'),step);
    assert.equal(await stage.locator('[data-animation=relay]').count(),1);
    assert.equal(await control.getAttribute('data-paused'),device==='guest' ? 'yes' : 'no');
    assert.equal(await button.evaluate(el=>el===document.activeElement),true);
    assert.deepEqual(await position(),initial);
    report.liveJourneys.push(lang+'-'+device);
  }
}

async function liveSlides(p,lang) {
  const deck = p.locator('.role-stage');
  await deck.evaluate(el=>el.scrollIntoView({block:'center',behavior:'instant'}));
  await p.locator('[data-screen=website]').evaluate(el=>el.click());
  await p.waitForTimeout(620);
  const box = await deck.boundingBox();
  const dir = lang==='en' ? -1 : 1;
  const x = box.x+box.width/2, y=box.y+box.height*.29;
  const crop = () => p.locator('[data-role-card=pos] .role-viewport').evaluate(el=>
    [el.offsetWidth,el.offsetHeight,getComputedStyle(el).getPropertyValue('--crop')]);
  const original = await crop();
  const before = await p.evaluate(()=>scrollY);
  await p.mouse.move(x,y);
  await p.mouse.down();
  await p.mouse.move(x+dir*80,y,{steps:5});
  assert.ok(((await deck.boundingBox()).x-box.x)*dir>16,lang+' photo follows drag');
  await p.mouse.up();
  await p.waitForTimeout(620);
  assert.equal(await p.locator('.role-card[data-place="0"]').getAttribute('data-role-card'),'pos');
  assert.deepEqual(await crop(),original,lang+' mobile photo crop is stable');
  assert.equal(await p.locator('#viewer').isVisible(),false);
  assert.equal(await p.evaluate(()=>scrollY),before);
  assert.ok(Math.abs((await deck.boundingBox()).x-box.x)<1);
  await p.locator('[data-role-step="-1"]').tap();
  await p.waitForTimeout(620);
  assert.equal(await p.locator('.role-card[data-place="0"]').getAttribute('data-role-card'),'website');
  await p.locator('[data-screen=kiosk]').tap();
  await p.locator('[data-screen=pos]').tap();
  await p.waitForTimeout(620);
  assert.equal(await p.locator('.role-card[data-place="0"]').getAttribute('data-role-card'),'pos');
  report.swipes.push(lang);
}

async function liveEquipment(p,lang) {
  const studio = p.locator('.studio');
  const toggle = studio.locator('[data-animation="equipment"]');
  const controls = studio.locator('#device-controls');
  const snapshot = () => studio.locator('.glass img:not([hidden])').evaluateAll(imgs=>imgs.map(img=>img.alt));
  await studio.evaluate(el=>{
    el.scrollIntoView({behavior:'instant',block:'center'});
    for (const surface of el.querySelectorAll('.role-surface')) {
      surface.style.setProperty('--cycle','1250ms');
      surface.style.setProperty('--stagger','0s');
    }
  });
  await p.waitForSelector('.studio:not(.paused)');
  await studio.locator('.glass img').evaluateAll(imgs=>Promise.all(imgs.map(img=>{ img.loading='eager'; return img.decode(); })));
  const initial = await snapshot();
  assert.equal(initial.length,5);
  await p.waitForFunction(before => [...document.querySelectorAll('.glass img:not([hidden])')].every((img,i)=>img.alt!==before[i]),initial);
  // Real touch coordinates avoid Playwright scrolling the target into view
  // again on retries during the label and expansion transitions.
  async function tap(target) {
    const {x,y,width,height} = await target.boundingBox();
    await p.touchscreen.tap(x+width/2,y+height/2);
  }
  const position = () => p.evaluate(()=>[scrollX,scrollY,location.href]);
  for (const id of ['pos','kiosk','kds','website','dashboard']) {
    const device = studio.locator('.glass-'+id);
    const screen = device.locator('img:not([hidden])');
    const before = await position();
    await tap(device.locator('.device-zoom'));
    await controls.waitFor();
    await p.waitForTimeout(660);
    assert.equal(await device.getAttribute('aria-expanded'),'true');
    const advance = label=>p.waitForFunction(old=>document.querySelector('.glass[aria-expanded=true] img:not([hidden])').alt!==old,label);
    const others = () => studio.locator('.glass[inert] img:not([hidden])').evaluateAll(imgs=>imgs.map(img=>img.alt));
    const idle = await others();
    assert.equal(idle.length,4);
    await advance(await screen.getAttribute('alt'));
    await tap(toggle);
    const paused = await screen.getAttribute('alt');
    assert.equal(await controls.locator('[data-device-step]').textContent(),paused);
    assert.equal(await toggle.getAttribute('data-paused'),'yes');
    assert.ok(await toggle.evaluate(el=>el.getBoundingClientRect().height>=40));
    if (id==='kiosk') {
      await p.waitForTimeout(1500);
      assert.equal(await screen.getAttribute('alt'),paused);
    }
    await tap(toggle);
    await advance(paused);
    assert.deepEqual(await others(),idle);
    await tap(controls.locator('[data-device-close]'));
    await p.waitForTimeout(700);
    assert.equal(await device.evaluate(el=>el===document.activeElement),true);
    assert.deepEqual(await position(),before);
    report.heroPlayback.push(lang+'-'+id);
  }
}

async function liveRoles(p,lang) {
  // Start with reduced motion, as on the layout checks, then opt into playback.
  const deck = p.locator('.role-deck');
  const toggle = deck.locator('[data-animation="roles"]');
  const frame = deck.locator('[data-place="0"] .role-surface img:not([hidden])');
  await p.locator('#showcase').evaluate(el=>el.scrollIntoView({behavior:'instant'}));
  assert.equal(await toggle.getAttribute('data-paused'),'yes');
  await deck.evaluate(el=>el.style.setProperty('--cycle','680ms'));
  await p.emulateMedia({reducedMotion:'no-preference'});
  await p.waitForSelector('.role-deck:not(.paused)');
  for(const id of ['kiosk','kds','dashboard','website','pos']) {
    await p.locator('[data-screen="'+id+'"]').click();
    const frames=deck.locator('[data-place="0"] .role-surface img');
    const count=await frames.count();
    for(let i=0;i<count;i++){
      await p.waitForFunction(n=>{
        const screen = document.querySelector('[data-place="0"] .role-surface');
        return !screen.children[n].hidden;
      },i);
      const action = await frame.getAttribute('alt');
      assert.equal(await deck.locator('.role-player > span').textContent(),action);
      if (id==='kiosk' && i===1) {
        await toggle.tap();
        const shown=await frame.getAttribute('src');
        await p.waitForTimeout(800);
        assert.equal(await frame.getAttribute('src'),shown);
        await toggle.tap();
      }
      if(id==='kds' && i===2) {
        await toggle.tap();
        const shown=await frame.getAttribute('src');
        await deck.locator('[data-place="0"] [data-role-zoom]').tap();
        await p.waitForSelector('#viewer[open]');
        await p.waitForTimeout(840);
        assert.equal(await frame.getAttribute('src'),shown);
        assert.equal(await p.locator('.viewer-film img:not([hidden])').evaluate(el=>new URL(el.src).pathname),shown);
        assert.equal(await p.locator('#viewer [data-animation="roles"]').getAttribute('data-paused'),'yes');
        await p.locator('[data-close]').tap();
        await p.waitForSelector('#viewer[open]', {state:'detached'});
        assert.equal(await toggle.getAttribute('data-paused'),'yes');
        await toggle.tap();
      }
      report.actions.push(lang+'-'+id+'-'+i);
    }
    await p.waitForFunction(()=>!document.querySelector('[data-place="0"] .role-surface img').hidden);
  }
  // Verify continuous playback on every device with a separate pass so the
  // earlier check can observe the full sequence at card size.
  const play = p.locator('#viewer [data-animation="roles"]');
  await deck.evaluate(el=>el.style.setProperty('--cycle','1250ms'));
  for(const id of ['dashboard','website','kds','pos','kiosk']){
    await p.locator('[data-screen="'+id+'"]').tap();
    const trigger = deck.locator('[data-place="0"] [data-role-zoom]');
    await trigger.tap();
    await p.waitForSelector('#viewer[open]');
    const picture = p.locator('.viewer-film img:not([hidden])');
    const opened = await picture.getAttribute('alt');
    await p.waitForFunction(label=>document.querySelector('.viewer-film img:not([hidden])').alt!==label,opened);
    await play.tap();
    const paused = await picture.getAttribute('alt');
    assert.equal(await frame.getAttribute('alt'),paused);
    assert.equal(await p.locator('#viewer .role-player > span').textContent(),paused);
    assert.equal(await play.getAttribute('data-paused'),'yes');
    assert.ok(await play.evaluate(el=>el.getBoundingClientRect().height >= 44));
    if (id==='kds') {
      await p.waitForTimeout(1400);
      assert.equal(await picture.getAttribute('alt'),paused);
      const canvas = p.locator('.viewer-canvas');
      await canvas.dispatchEvent('pointerdown');
      const x=await canvas.evaluate(el=>{el.scrollLeft=90;return el.scrollLeft;});
      assert.ok(x>0);
      await play.tap();
      await p.waitForFunction(label=>document.querySelector('.viewer-film img:not([hidden])').alt!==label,paused);
      assert.equal(await canvas.evaluate(el=>el.scrollLeft),x);
      assert.equal(await p.locator('.screen-map img').evaluate(img=>img.src),await picture.evaluate(img=>img.src));
    } else await play.tap();
    await p.locator('[data-close]').tap();
    await p.waitForSelector('#viewer[open]', {state:'detached'});
    assert.equal(await toggle.getAttribute('data-paused'),'no');
    assert.equal(await trigger.evaluate(el=>el===document.activeElement),true);
    report.playingZoom.push(lang+'-'+id);
  }
  await p.evaluate(()=>window.scrollTo({top:0,behavior:'instant'}));
  await p.waitForSelector('.role-deck.paused');
}

async function roles(p,label,lang,width) {
  const ids = ['pos','dashboard','kiosk','kds','website'];
  const selected = async id => {
    assert.equal(await p.locator('[data-place="0"]').getAttribute('data-role-card'),id);
    assert.equal(await p.locator('[data-screen][aria-pressed="true"]').getAttribute('data-screen'),id);
    assert.equal(await p.locator('[data-role-dot][aria-pressed="true"]').getAttribute('data-role-dot'),String(ids.indexOf(id)));
    assert.equal(await p.locator('.screen-panel:visible').getAttribute('id'),'panel-'+id);
    assert.equal(await p.locator('[data-explore]:visible').count(),1);
  };
  await p.locator('#showcase').evaluate(el=>el.scrollIntoView());
  await p.locator('.role-photo,.role-glass img').evaluateAll(imgs=>Promise.all(imgs.map(el=>{el.loading='eager';return el.decode()})));
  for (const id of ids) {
    await p.locator('[data-screen="'+id+'"]').click();
    await selected(id);
    const bounds = await p.locator('.role-card[data-place="0"]').evaluate(card=>{
      const box = card.getBoundingClientRect();
      return [...card.querySelectorAll('.role-story *')].filter(el=>{
        if (!el.getClientRects().length) return false; // Hidden play/pause glyph
        const r = el.getBoundingClientRect();
        return r.top < box.top || r.bottom > box.bottom || r.left < box.left || r.right > box.right || el.scrollWidth>el.clientWidth+2;
      }).map(el=>el.tagName);
    });
    assert.deepEqual(bounds,[],label+' card '+id);
    if (lang==='ar' && [390,1440].includes(width)) await save(p,label+'-role-'+id);
    const photo = p.locator('[data-place="0"] .role-glass img:not([hidden])');
    const mapped = {pos:'pos',dashboard:'owner-week',kiosk:'kiosk-empty',kds:'kds',website:'petal-menu'};
    const url = '/assets/tour/'+mapped[id]+'-'+lang+'.webp';
    assert.equal(await photo.getAttribute('src'),url);
    assert.ok(await photo.evaluate(img => {
      const art = img.closest('.role-art').getBoundingClientRect(), glass = img.getBoundingClientRect();
      return glass.left>art.left && glass.right<art.right && glass.top>art.top && glass.bottom<art.bottom &&
        glass.width > art.width*.2 && glass.height > art.height*.19;
    }), 'projected image is inside '+id+' photo');
    if ([390,1440].includes(width)) {
      const trigger=p.locator('[data-place="0"] [data-role-zoom] .device-zoom');
      const before=await p.evaluate(()=>[scrollY,location.href]);
      if(width===390) await trigger.tap();
      else await trigger.click();
      const full=p.locator('#viewer[open] .viewer-film img:not([hidden])');
      assert.equal(await p.locator('#viewer [data-animation="roles"]').getAttribute('data-paused'),'yes');
      await full.evaluate(el=>el.decode());
      assert.equal(await full.evaluate(el=>new URL(el.src).pathname),url);
      await p.locator('[data-close]').click();
      await p.waitForSelector('#viewer[open]', {state:'detached'});
      assert.deepEqual(await p.evaluate(()=>[scrollY,location.href]),before);
      await selected(id);
      report.roleZoom.push(label+'-'+id);
    }
    report.roles.push(label+'-'+id);
  }
  const arrow=p.locator('[data-role-step="1"]');
  if(width===390) await arrow.tap();
  else await arrow.click();
  await selected('pos');
  await p.locator('[data-role-step="-1"]').click();
  await selected('website');
  await p.locator('[data-role-dot="2"]').click();
  await selected('kiosk');
  await p.keyboard.press(lang==='en'?'ArrowRight':'ArrowLeft');
  await selected('kds');
  if (width>860) {
    await p.locator('[data-place="-1"] [data-neighbor]').click();
    await selected('kiosk');
  }
  await p.locator('[data-screen="pos"]').click();
  await p.locator('[data-explore]:visible').click();
  assert.ok(await p.locator('.screen-demo').evaluate(el=>el===document.activeElement));
  for(const i of [0,1]) {
    await p.locator('#panel-pos [data-select="'+i+'"]').click();
    const shot=p.locator('#panel-pos [data-shot]:visible');
    await shot.locator('img').evaluate(el=>el.decode());
    assert.equal(await shot.getAttribute('data-shot'),String(i));
    assert.equal(await p.locator('[data-pos-note]:visible').getAttribute('data-pos-note'),String(i));
    if (lang==='ar' && [390,1440].includes(width)) await save(p,label+'-till-'+i,'.screen-demo');
  }
  await p.locator('[data-to-roles]').click();
  await p.locator('[data-screen="dashboard"]').click();
  await p.locator('[data-screen="pos"]').click();
  assert.equal(await p.locator('#panel-pos [data-shot]:visible').getAttribute('data-shot'),'1');
  await p.evaluate(()=>window.scrollTo({top:0,behavior:'instant'}));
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
  await p.locator('.studio .glass img:not([hidden])').evaluateAll(imgs => Promise.all(imgs.map(el => el.decode())));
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
      const relay = /^(guest|desk)-/.test(name);
      const photo = p.locator(relay ? '.viewer-film [data-frame]:not([hidden])' : '.viewer-canvas > img');
      if (relay) assert.equal(await p.locator('#viewer [data-animation=relay]').getAttribute('data-paused'),'yes');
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
  await click('[data-explore]:visible');
  const panel = '#panel-website';
  const shot = p.locator(panel+' [data-shot]:visible');
  const current = () => shot.getAttribute('data-shot');
  assert.match(await shot.getAttribute('href'),/louza-menu-/);
  await click(panel+' [data-select="0"]');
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
      await roles(p,id,lang,w);
      if ([390,1440].includes(w)) {
        await save(p,id+'-home');
        await interactions(p,lang,w);
      }
      report.matrix.push(id);
      await p.close();
    }
    const live = await visit(lang,390,844);
    await liveRoles(live,lang);
    await liveEquipment(live,lang);
    await liveSlides(live,lang);
    await liveJourney(live,lang);
    await live.close();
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
  console.log('PASS',report.matrix.length,'viewports,',report.roles.length,'role cards,',report.liveJourneys.length,'live order previews,',report.swipes.length,'live swipes,',report.heroPlayback.length,'hero animations,',report.actions.length,'automatic frames,',report.playingZoom.length,'playing in zoom,',report.roleZoom.length,'projected screen previews,',report.devices.length,'device previews,',report.previews.length,'new zoom paths,',report.fallbacks.length,'without JS,',report.journeys.length,'orders, one intercepted lead.');
} finally {
  await browser.close();
  await writeFile(join(out,'report.json'), JSON.stringify({...report, errors},null,2));
}
