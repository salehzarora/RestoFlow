// Run the shipped client code with a small, in-memory fixture and no network.
// Geometry, native dialog behaviour and real focus are checked by the browser suite.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const source = readFileSync(new URL('../src/main.js', import.meta.url), 'utf8');
const css = readFileSync(new URL('../src/styles.css', import.meta.url), 'utf8');

function node(dataset = {}, children = {}) {
  const listeners = {};
  const attrs = {};
  const classes = new Set();
  return {
    dataset,
    style: { setProperty(key,value) { this[key] = value; } },
    insertBefore(child) { child.parentElement = this; },
    append(child) { child.parentElement = this; },
    classList: {
      add: name => classes.add(name),
      toggle(name, on = !classes.has(name)) { if (on) classes.add(name); else classes.delete(name); return on; },
      contains: name => classes.has(name),
      remove: name => classes.delete(name),
    },
    querySelectorAll: key => [children[key] ?? []].flat(),
    querySelector(key) { return this.querySelectorAll(key)[0] ?? null; },
    setAttribute(key, value) { attrs[key] = String(value); },
    removeAttribute(key) { delete attrs[key]; },
    getAttribute: key => attrs[key],
    hasAttribute: key => key.startsWith('data-') && key.slice(5) in dataset,
    matches() { return false; },
    dispatchEvent(e) { this.emit(e.type); },
    removeEventListener(type, fn) { listeners[type] = listeners[type]?.filter(f => f !== fn); },
    focus() {}, scrollIntoView() {},
    closest() { return this; },
    addEventListener(type, callback) { (listeners[type] ??= []).push(callback); },
    emit(type, event = {}) {
      const e = { target: this, preventDefault() { this.defaultPrevented = true; }, ...event };
      for (const callback of listeners[type] ?? []) callback(e);
      return e;
    },
  };
}

function boot(code, initialReduced = false) {
  const t = JSON.parse(readFileSync(new URL('../src/locales/' + code + '.json', import.meta.url), 'utf8'));
  const animation = () => node({ pause: t.motion.pause, play: t.motion.play });
  const devices = ['dashboard', 'pos', 'kds', 'kiosk', 'website'].map(device => {
    const button = node({ device, show: t.screens.find(s => s.id === device).label, hide: t.nav.close });
    button.setAttribute('aria-expanded', 'false');
    button.setAttribute('aria-controls', 'device-controls');
    button.disabled = true;
    return button;
  });
  const close = node({ deviceClose: '' });
  const titles = t.screens.map(s => node({ deviceTitle: s.id }));
  const controls = node({}, { '[data-device-close]': close, '[data-device-title]': titles });
  controls.hidden = true;
  const equipment = { '[data-device]': devices, '#device-controls': controls };
  const studio = node({}, { '[data-animation]': animation(), ...equipment });
  studio.contains = el => [studio, ...devices, controls, close].includes(el);
  const steps = t.motion.labels.map((_, i) => node({ step: String(i) }));
  steps[0].setAttribute('aria-current', 'step');
  const stage = node({ phase: '0' }, {
    '[data-animation]': animation(), '[data-step]': steps,
    '[data-caption]': steps.map(s => node({ caption: s.dataset.step })),
    '[data-frame]': steps.flatMap(s => [node({ frame: s.dataset.step }), node({ frame: s.dataset.step })]),
  });
  for (const key of ['frame', 'caption']) {
    for (const el of stage.querySelectorAll('[data-' + key + ']')) el.hidden = el.dataset[key] !== '0';
  }
  const dishes = t.order.brands.flatMap(brand => brand.items);
  const checkout = {
    '.phone-swipe': node(), '[data-scroll]': [-1, 1].map(scroll => node({ scroll: String(scroll) })),
    '[data-line]': dishes.map((_, i) => node({ line: String(i) })),
    '[data-tracking]': [0, 1, 2, 3].map(tracking => node({ tracking: String(tracking) })),
    '.inbox-idle': node(), '.inbox-order': node(), '.menu-pages': node(), '.completed': node(),
    '[data-send]': node(), '[data-accept]': node(), '[data-done]': node(), '[data-retry]': node(),
  };
  const screens = t.screens.map(s => Object.assign(node({ screen: s.id }), { textContent: s.label }));
  const panels = t.screens.map(s => Object.assign(node({}, {
    '[data-shot]': s.shots.map((shot, i) => Object.assign(node({ shot: String(i) }, { img: { alt: shot.caption } }), { href: shot.src })),
    '[data-select]': (s.id === 'website' ? dishes : s.shots).map((_, i) => node({ select: String(i) })),
    '[data-detail]': s.id === 'dashboard' ? s.shots.map((_, i) => node({ detail: String(i) })) : [],
    '[data-offset]': s.id === 'kiosk' ? [-1, 1].map(offset => node({ offset: String(offset) }, { img: node() })) : [],
    '[data-enlarge]': node(),
    ...(s.id === 'website' ? checkout : {}),
  }), { id: 'panel-' + s.id }));
  const shop = panels.find(p => p.id === 'panel-website');
  const viewer = Object.assign(node(), {
    showModal() { this.open = true; },
    close() { this.open = false; this.emit('close'); },
  });
  const image = node();
  const canvas = Object.assign(node({}, { img: image }), { scrollTo() {} });
  const zoom = node({ actual: t.gallery.actual, fit: t.gallery.fit }, { span: node() });
  const toggle = node();
  const mobile = node();
  const first = node();
  const last = node();
  const document = node({}, {
    ...equipment,
    '.screen-picker': node(), '.nav-toggle': toggle, '.relay': stage, '.studio': studio, '#panel-website': shop,
    '[data-screen]': screens, '.screen-panel': panels, '#viewer': viewer,
    '.viewer-canvas': canvas, '[data-zoom]': zoom, '[data-tab]': t.screens.map(s => node({ tab: s.id })),
    '#viewer-label': node(), '[data-position]': node(), '[data-close]': node(),
    '[data-move]': [node({ move: '-1' }), node({ move: '1' })],
  });
  document.documentElement = Object.assign(node(), { dir: t.dir });
  document.body = { style: {} };
  document.getElementById = id => ({ 'mobile-menu': mobile, 'device-controls': controls })[id] ?? null;
  mobile.hidden = true;
  mobile.querySelectorAll = () => [first, last];
  mobile.contains = el => el === first || el === last;
  for (const el of [toggle, first, last, ...devices, close]) el.focus = () => { document.activeElement = el; };
  const window = node();
  const register = window.addEventListener.bind(window);
  window.addEventListener = (type, listener, options) => {
    if (type === 'scroll') assert.equal(options?.passive, true, 'passive scroll listener');
    register(type, listener);
  };
  const reduced = Object.assign(node(), { matches: initialReduced });
  const observers = new Map();
  class IntersectionObserver {
    constructor(callback) { this.callback = callback; }
    observe(element) { observers.set(element, this.callback); }
  }
  window.IntersectionObserver = IntersectionObserver;
  window.matchMedia = () => reduced;
  const intervals = new Set();
  const visible = (el, on) => observers.get(el)([{ target: el, isIntersecting: on }]);
  const tick = () => [...intervals].forEach(run => run());
  vm.runInNewContext(source, {
    document, window, Event, IntersectionObserver,
    setInterval(run) { const handle = () => run(); intervals.add(handle); return handle; },
    clearInterval(run) { intervals.delete(run); },
    setTimeout(run) { run(); },
    fetch: () => assert.fail('unexpected network call'),
  });
  return { t, document, window, toggle, mobile, first, last, stage, studio, steps, reduced,
    visible, tick, intervals, shop, screens, panels, viewer, image, zoom };
}

test('normal scrolling and reduced-motion preferences are preserved', () => {
  assert.doesNotMatch(source, /addEventListener\(\s*['"](?:wheel|mousewheel|touchmove|touchstart)['"]/);
  // Repeating decoration belongs only to scenes with a pause control.
  // Their live controls, visibility gates and timers are exercised below.
  const loops = css.matchAll(/([^{}]+)\{[^{}]*animation(?:-iteration-count)?\s*:[^{};]*\binfinite\b[^{}]*\}/gi);
  for (const [, selectors] of loops) {
    for (const selector of selectors.split(/,(?![^()]*\))/)) {
      assert.match(selector, /\.(?:studio|relay|growth|rise|rise-head|rise-shadow|columns|receipt-main|receipt-kiosk|paper-slot|paper|touch-ring|tap-wave|kitchen-flash|payment-flash|role-surface)\b/,
        'loop outside a pausable scene: ' + selector.trim());
    }
    assert.match(css, /\.role-deck\.paused \.role-surface::after[^{}]*\{[^}]*animation-play-state\s*:\s*paused/);
    for (const scene of ['studio', 'relay']) {
      assert.match(css, new RegExp('\\.' + scene + '\\.paused\\s*\\*[^{}]*\\{[^}]*animation-play-state\\s*:\\s*paused'));
    }
    assert.match(css, /\.no-js[^{]*\{[^}]*animation(?:-play-state)?:\s*(?:none|paused)/);
  }
  assert.match(css, /prefers-reduced-motion:\s*reduce\)[\s\S]*?animation(?:-iteration-count:\s*1|:\s*none)/);
  assert.doesNotMatch(source, /\b(?:localStorage|sessionStorage|sendBeacon|XMLHttpRequest)\b/);
  assert.equal((source.match(/\bfetch\(/g) || []).length, 1);
  assert.match(source, /\bfetch\(form\.action,/);
});

test('the mobile menu keeps keyboard focus inside and returns it on Escape or resize', () => {
  const { document, window, toggle, mobile, first, last } = boot('ar');
  toggle.emit('click');
  assert.equal(toggle.getAttribute('aria-expanded'), 'true');
  assert.equal(mobile.hidden, false);
  assert.equal(document.activeElement, first);
  toggle.focus();
  document.emit('keydown', { key: 'Tab', shiftKey: true });
  assert.equal(document.activeElement, last);
  document.emit('keydown', { key: 'Tab' });
  assert.equal(document.activeElement, toggle);
  first.focus();
  document.emit('keydown', { key: 'Escape' });
  assert.equal(mobile.hidden, true);
  assert.equal(document.activeElement, toggle);
  toggle.emit('click');
  window.innerWidth = 1440;
  window.emit('resize');
  assert.equal(toggle.getAttribute('aria-expanded'), 'false');
  assert.equal(mobile.hidden, true);
  assert.equal(document.body.style.overflow, '');
});

test('the five phone and cashier frames play only while visible and can be paused independently', () => {
  const { t, document, stage, steps, studio, visible, viewer, tick, intervals } = boot('en');
  const stageToggle = stage.querySelector('[data-animation]');
  const heroToggle = studio.querySelector('[data-animation]');
  assert.ok(stage.classList.contains('paused') && studio.classList.contains('paused'));
  assert.equal(intervals.size, 0);
  visible(studio, true);
  assert.equal(intervals.size, 0, 'equipment remains in view without a rotating hero timer');
  visible(stage, true);
  assert.equal(intervals.size, 1);
  for (let i = 0; i < steps.length; i++) {
    assert.equal(Number(stage.dataset.phase), i);
    assert.equal(steps[i].getAttribute('aria-current'), 'step');
    assert.equal(steps.filter(s => s.getAttribute('aria-current')).length, 1);
    const shown = key => stage.querySelectorAll('[data-' + key + ']').filter(e => !e.hidden).map(e => Number(e.dataset[key]));
    assert.deepEqual(shown('caption'), [i]);
    assert.deepEqual(shown('frame'), [i, i]);
    tick();
  }
  assert.equal(Number(stage.dataset.phase), 0);
  heroToggle.emit('click');
  assert.ok(studio.classList.contains('paused'));
  assert.equal(heroToggle.getAttribute('aria-label'), t.motion.play);
  assert.equal(intervals.size, 1);
  steps[3].emit('click');
  tick();
  assert.equal(Number(stage.dataset.phase), 3);
  assert.equal(intervals.size, 0);
  stageToggle.emit('click');
  tick();
  assert.equal(Number(stage.dataset.phase), 4);
  stageToggle.emit('click');
  assert.equal(intervals.size, 0);
  assert.equal(stageToggle.getAttribute('aria-label'), t.motion.play);
  stageToggle.emit('click');
  heroToggle.emit('click');
  // The journey owns this dialog while its original control is inside.
  const [active] = intervals;
  const original = stageToggle.closest;
  stageToggle.closest = selector => selector === 'dialog' ? viewer : null;
  viewer.open = true;
  viewer.emit('opened');
  visible(stage,false);
  assert.deepEqual([...intervals], [active]);
  assert.ok(!stage.classList.contains('paused') && studio.classList.contains('paused'));
  tick();
  assert.equal(Number(stage.dataset.phase), 0);
  visible(stage,true);
  viewer.close();
  stageToggle.closest = original;
  assert.equal(intervals.size,1);
  assert.equal([...intervals][0],active,'opening and closing preserve the running timer');
  for (const setHidden of [
    hidden => { document.hidden = hidden; document.emit('visibilitychange'); },
    hidden => { viewer.open = hidden; viewer.emit(hidden ? 'opened' : 'close'); },
    hidden => { visible(studio, !hidden); visible(stage, !hidden); },
  ]) {
    setHidden(true);
    assert.equal(intervals.size, 0);
    assert.ok(stage.classList.contains('paused') && studio.classList.contains('paused'));
    setHidden(false);
    assert.equal(intervals.size, 1);
    assert.ok(!stage.classList.contains('paused') && !studio.classList.contains('paused'));
  }
});

test('reduced motion on initial load and on a preference change keeps direct navigation available', () => {
  const { stage, studio, steps, reduced, visible, intervals, tick } = boot('he', true);
  visible(stage, true);
  visible(studio, true);
  assert.equal(intervals.size, 0);
  assert.ok(studio.classList.contains('paused'));
  steps[4].emit('click');
  tick();
  assert.equal(Number(stage.dataset.phase), 4);
  reduced.emit('change', { matches: false });
  assert.equal(intervals.size, 1);
  reduced.emit('change', { matches: true });
  assert.equal(intervals.size, 0);
  assert.ok(stage.classList.contains('paused') && studio.classList.contains('paused'));
});

test('bookmarks from the previous product cards and floor story still open the correct gallery', () => {
  const { t, screens, panels, window, document } = boot('ar');
  const dashboard = t.screens.find(screen => screen.id === 'dashboard').shots[0].src;
  for (const [hash, panelId, capture] of [
    ['#story', 'pos', 'tables'], ['#showcase-kds', 'kds', 'kds'],
    ['#dashboard', 'dashboard', dashboard], ['#product-dashboard', 'dashboard', dashboard],
    ['#showcase-dashboard', 'dashboard', dashboard],
  ]) {
    screens[0].emit('click');
    let scrolled = false;
    document.querySelector('.screen-picker').scrollIntoView = () => { scrolled = true; };
    window.location = { hash };
    window.emit('hashchange');
    const index = screens.findIndex(screen => screen.dataset.screen === panelId);
    assert.ok(scrolled, hash + ' scrolls to the gallery');
    assert.equal(panels[index].hidden, false);
    assert.equal(panels[index].querySelectorAll('[data-shot]').find(el => !el.hidden).href, capture);
  }
});

test('all five devices expand in place and close by button, Escape or a second click without changing the gallery', () => {
  for (const code of ['ar', 'en', 'he']) {
    const { studio, document, window, panels, screens, viewer } = boot(code);
    const devices = studio.querySelectorAll('[data-device]');
    const controls = studio.querySelector('#device-controls');
    const titles = controls.querySelectorAll('[data-device-title]');
    const close = controls.querySelector('[data-device-close]');
    const gallery = panels.find(p => p.id === 'panel-kds');
    screens.find(b => b.dataset.screen === 'kds').emit('click');
    window.location = { hash: '#top' };
    document.querySelector('.screen-picker').scrollIntoView = () => assert.fail('device scrolled to the gallery');
    const check = active => {
      const open = !!active;
      assert.equal(studio.classList.contains('device-open'), open, code + ' equipment state');
      assert.equal(controls.hidden, !open);
      const playback = studio.querySelector('[data-animation]');
      if (open) assert.equal(playback.parentElement, controls);
      assert.ok(!playback.inert);
      if (open) {
        const id = active.dataset.device;
        assert.equal(studio.dataset.openDevice, id);
        assert.deepEqual(titles.filter(t => !t.hidden).map(t => t.dataset.deviceTitle), [id]);
      }
      for (const button of devices) {
        const name = code + ' ' + button.dataset.device;
        assert.equal(button.disabled, false, name + ' enabled by JS');
        assert.equal(button.getAttribute('aria-expanded'), String(button === active), name + ' accessible state');
        assert.equal(!!button.inert, open && button !== active, name + ' interaction state');
      }
      assert.equal(window.location.hash, '#top');
      assert.equal(gallery.hidden, false);
      assert.ok(!viewer.open);
    };
    check(null);
    for (const device of devices) {
      for (const dismiss of [
        () => close.emit('click'),
        () => studio.emit('keydown', { key: 'Escape', target: close }),
        () => device.emit('click'),
      ]) {
        device.emit('click');
        check(device);
        dismiss();
        check(null);
      }
    }
  }
});

test('dashboard links open the gallery and its controls and viewer keep the matching report explanation visible', () => {
  for (const code of ['ar', 'en', 'he']) {
    const { document, panels, viewer, image } = boot(code);
    const panel = panels.find(p => p.id === 'panel-dashboard');
    const buttons = panel.querySelectorAll('[data-select]');
    const shots = panel.querySelectorAll('[data-shot]');
    const details = panel.querySelectorAll('[data-detail]');
    const check = i => {
      assert.equal(panel.hidden, false);
      const expected = [String(i)];
      assert.deepEqual(buttons.filter(b => b.getAttribute('aria-pressed') === 'true').map(b => b.dataset.select), expected);
      assert.deepEqual(shots.filter(s => !s.hidden).map(s => s.dataset.shot), expected);
      assert.deepEqual(details.filter(d => !d.hidden).map(d => d.dataset.detail), expected);
    };
    document.querySelectorAll('[data-tab]').find(a => a.dataset.tab === 'dashboard').emit('click');
    check(0);
    for (const [i, button] of buttons.entries()) {
      button.emit('click');
      check(i);
    }
    panel.querySelector('[data-enlarge]').emit('click');
    assert.ok(viewer.open);
    document.querySelectorAll('[data-move]').find(b => b.dataset.move === '1').emit('click');
    assert.equal(image.src, shots[0].href);
    viewer.close();
    check(0);
  }
});

test('both kiosk colours include matching menus and floor plans', () => {
  const { screens, panels } = boot('ar');
  const i = screens.findIndex(s => s.dataset.screen === 'kiosk');
  screens[i].emit('click');
  const kiosk = panels[i];
  const select = kiosk.querySelectorAll('[data-select]');
  for (const [brand, table] of [[0, 2], [1, 3]]) {
    select[brand].emit('click');
    assert.equal(select[table].hidden, false);
    select[table].emit('click');
    const active = kiosk.querySelectorAll('[data-shot]').filter(s => !s.hidden);
    assert.deepEqual(active.map(s => s.href), [brand ? 'pink-table' : 'table']);
    assert.equal(kiosk.classList.contains('pink'), Boolean(brand));
  }
});

for (const code of ['ar','en','he']) {
  test(code + ': website selection stays attached to the same dish through cashier acceptance and pickup', () => {
    const { t, screens, shop, tick, visible, stage, viewer, document, image } = boot(code);
    visible(stage, true);
    screens.find(screen => screen.dataset.screen === 'website').emit('click');
    const swipe = shop.querySelector('.phone-swipe');
    const arrows = shop.querySelectorAll('[data-scroll]');
    const shots = shop.querySelectorAll('[data-shot]');
    const current = () => shots.findIndex(el => !el.hidden);
    const lines = shop.querySelectorAll('[data-line]');
    const controls = ['send', 'accept', 'done', 'retry'].map(key => shop.querySelector('[data-' + key + ']'));
    assert.equal(lines.length, 6);
    assert.equal(current(), 0);
    const dx = t.dir === 'rtl' ? 60 : -60;
    swipe.emit('pointerdown', { clientX: 100, clientY: 100 });
    swipe.emit('pointerup', { clientX: 100 + dx, clientY: 103 });
    assert.equal(current(), 1);
    swipe.emit('pointerdown', { clientX: 100, clientY: 100 });
    swipe.emit('pointerup', { clientX: 100 + dx, clientY: 210 });
    assert.equal(current(), 1, 'vertical scrolling keeps the dish');
    arrows[0].emit('click');
    assert.equal(current(), 0);
    swipe.emit('keydown', { key: t.dir === 'rtl' ? 'ArrowRight' : 'ArrowLeft' });
    assert.equal(current(), 5, 'backwards wraps to the last menu');
    for (let item = 0; item < lines.length; item++) {
      arrows[1].emit('click');
      for (let phase = 0; phase < controls.length; phase++) {
        tick();
        assert.equal(Number(shop.dataset.progress), phase);
        assert.equal(current(), phase * lines.length + item);
        assert.equal(lines.findIndex(el => !el.hidden), item);
        assert.equal(controls[phase].hidden, false);
        assert.equal(shop.querySelector('.inbox-order').hidden, phase === 0);
        assert.equal(shop.querySelector('.completed').hidden, phase !== 3);
        assert.ok(arrows.every(a => a.disabled === (phase !== 0)));
        if (phase > 0) {
          shop.querySelector('[data-enlarge]').emit('click');
          assert.ok(viewer.open);
          assert.ok(document.querySelectorAll('[data-move]').every(el => el.hidden));
          assert.equal(document.querySelector('[data-position]').textContent, '1 / 1');
          for (const key of ['ArrowLeft', 'ArrowRight']) {
            viewer.emit('keydown', { key });
            assert.equal(current(), phase * lines.length + item, 'a status capture cannot change the pending order');
            assert.equal(image.src, shots[current()].href);
          }
          viewer.close();
        }
        controls[phase].emit('click');
      }
      assert.equal(current(), item);
    }
  });

  test(code + ': the viewer wraps in reading order, supports zoom and preserves modified link clicks', () => {
    const { t, panels, screens, zoom, viewer, image } = boot(code);
    const forward = t.dir === 'rtl' ? 'ArrowLeft' : 'ArrowRight';
    const reverse = t.dir === 'rtl' ? 'ArrowRight' : 'ArrowLeft';
    for (const [i, panel] of panels.entries()) {
      screens[i].emit('click');
      assert.equal(screens[i].getAttribute('aria-pressed'), 'true');
      assert.equal(panels.filter(p => !p.hidden).length, 1);
      const shots = panel.querySelectorAll('[data-shot]').slice(0, panel.id === 'panel-website' ? 6 : undefined);
      assert.equal(shots[0].emit('click', { ctrlKey: true }).defaultPrevented, undefined);
      assert.equal(shots[0].emit('click').defaultPrevented, true);
      assert.equal(image.src, shots[0].href);
      viewer.emit('keydown', { key: reverse });
      assert.equal(image.src, shots.at(-1).href);
      assert.equal(image.alt, t.screens[i].shots[shots.length - 1].caption);
      zoom.emit('click');
      assert.equal(zoom.getAttribute('aria-pressed'), 'true');
      assert.equal(viewer.emit('keydown', { key: forward }).defaultPrevented, undefined);
      assert.equal(image.src, shots.at(-1).href);
      zoom.emit('click');
      assert.equal(viewer.emit('keydown', { key: forward }).defaultPrevented, true);
      assert.equal(image.src, shots[0].href);
      viewer.close();
    }
  });
}
