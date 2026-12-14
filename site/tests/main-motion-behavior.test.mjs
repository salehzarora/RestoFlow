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
    classList: {
      toggle(name, on) { if (on) classes.add(name); else classes.delete(name); },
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
    closest() { return this; },
    addEventListener(type, callback) { (listeners[type] ??= []).push(callback); },
    emit(type, event = {}) {
      const e = { target: this, preventDefault() { this.defaultPrevented = true; }, ...event };
      for (const callback of listeners[type] ?? []) callback(e);
      return e;
    },
  };
}

function boot(code) {
  const t = JSON.parse(readFileSync(new URL('../src/locales/' + code + '.json', import.meta.url), 'utf8'));
  const brands = t.order.brands.map(b => node({ brand: b.id }));
  const steps = t.order.steps.map((s, i) => node({ step: String(i), action: s.action }));
  const counters = t.order.brands.map(b => node({ counter: b.id }, {
    '[data-view]': ['0','1','2 3 4 5','3 4','5'].map(view => node({ view })),
    '[data-dish]': b.items.map((item, i) => node({ dish: String(i), price: String(item.price) }, {
      '.dish-name': { textContent: item.title }, img: { src: b.id + '-' + i },
    })),
    '[data-next] span': node(), '[data-title]': node(), '.ordered-photo': node(),
    '[data-total]': node(), '[data-count]': [node(), node()],
    '[data-qty="-1"]': node({ qty: '-1' }), '[data-qty="1"]': node({ qty: '1' }),
  }));
  const screens = t.screens.map(s => Object.assign(node({ screen: s.id }), { textContent: s.label }));
  const panels = t.screens.map(s => node({}, {
    '[data-shot]': s.shots.map(shot => Object.assign(node({}, { img: { alt: shot.caption } }), { href: shot.src })),
    '[data-select]': s.shots.map(() => node()), '[data-enlarge]': node(),
  }));
  const viewer = Object.assign(node(), {
    showModal() { this.open = true; }, close() { this.open = false; },
  });
  const image = node();
  const canvas = Object.assign(node({}, { img: image }), { scrollTo() {} });
  const zoom = node({ actual: t.gallery.actual, fit: t.gallery.fit }, { span: node() });
  const stage = node();
  const book = node();
  const store = node({ tab: 'website' });
  const close = node();
  const toggle = node();
  const mobile = node();
  const first = node();
  const last = node();
  const document = node({}, {
    '.nav-toggle': toggle,
    '[data-brand]': brands, '[data-step]': steps, '[data-counter]': counters, '.demo-stage': stage,
    '.journey': node(), '[data-back]': node({ back: '' }), '[data-book]': book, '[data-open-store]': store,
    '[data-role-title]': node(), '[data-index]': node(), '[data-screen]': screens, '.screen-panel': panels,
    '#viewer': viewer, '.viewer-canvas': canvas, '[data-zoom]': zoom, '[data-tab]': [store],
    '#viewer-label': node(), '[data-position]': node(), '[data-close]': close,
    '[data-move]': [node({ move: '-1' }),node({ move: '1' })],
  });
  document.documentElement = Object.assign(node(), { dir: t.dir });
  document.body = { style: {} };
  document.getElementById = id => id === 'mobile-menu' ? mobile : null;
  mobile.hidden = true;
  mobile.querySelectorAll = () => [first, last];
  mobile.contains = el => el === first || el === last;
  for (const el of [toggle, first, last]) el.focus = () => { document.activeElement = el; };
  const window = node();
  const register = window.addEventListener.bind(window);
  window.addEventListener = (type, listener, options) => {
    if (type === 'scroll') assert.equal(options?.passive, true, 'passive scroll listener');
    register(type, listener);
  };
  vm.runInNewContext(source, { document, window, fetch: () => assert.fail('unexpected network call') });
  const click = target => stage.emit('click', { target });
  const next = () => click(node({ next: '' }));
  const back = () => click(document.querySelector('[data-back]'));
  return { t, document, window, toggle, mobile, first, last, brands, steps, counters, stage, click, next, back, book, store, screens, panels, viewer, image, zoom, close };
}

test('normal scrolling and reduced-motion preferences are preserved', () => {
  assert.doesNotMatch(source, /addEventListener\(\s*['"](?:wheel|mousewheel|touchmove|touchstart)['"]/);
  assert.doesNotMatch(css, /animation[^;{}]*\binfinite\b/i);
  assert.match(css, /prefers-reduced-motion:\s*reduce/);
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

test('a selected dish and bounded quantity follow the same ticket through checkout, prep and pickup', () => {
  const { t, stage, click, next, back, steps, counters, book, store } = boot('ar');
  const counter = counters[0];
  const dish = t.order.brands[0].items[1];
  const add = counter.querySelector('[data-qty="1"]');
  const remove = counter.querySelector('[data-qty="-1"]');
  const total = counter.querySelector('[data-total]');
  const views = counter.querySelectorAll('[data-view]');
  next();
  click(counter.querySelectorAll('[data-dish]')[1]);
  assert.equal(remove.disabled, true);
  for (let i = 0; i < 10; i++) click(add);
  assert.equal(add.disabled, true);
  assert.equal(total.textContent, '₪' + dish.price * 9);
  click(remove);
  next();
  back();
  for (let step = 1; step < steps.length; step++) {
    assert.equal(Number(stage.dataset.phase), step);
    assert.equal(steps[step].getAttribute('aria-current'), 'step');
    assert.equal(steps.filter(s => s.getAttribute('aria-current')).length, 1);
    assert.equal(views[2].hidden, step < 2);
    assert.equal(views[3].hidden, step !== 3 && step !== 4);
    assert.equal(views[4].hidden, step !== 5);
    assert.equal(book.hidden, step !== 5);
    assert.equal(store.hidden, step === 5);
    assert.equal(counter.querySelector('[data-next] span').textContent, t.order.steps[step].action);
    assert.equal(counter.querySelector('[data-title]').textContent, dish.title);
    assert.equal(total.textContent, '₪' + dish.price * 8);
    for (const count of counter.querySelectorAll('[data-count]')) assert.equal(Number(count.textContent), 8);
    next();
  }
  assert.equal(Number(stage.dataset.phase), 0);
  assert.equal(total.textContent, '₪' + t.order.brands[0].items[0].price);
});

test('changing restaurants resets the cart and selects the matching website in the viewer', () => {
  const { t, stage, click, next, brands, counters, store, viewer, image, close } = boot('he');
  for (const [i, brand] of brands.entries()) {
    brand.emit('click');
    const data = t.order.brands[i];
    const counter = counters[i];
    assert.equal(Number(stage.dataset.phase), 0);
    assert.equal(counter.hidden, false);
    assert.equal(counters.filter(c => !c.hidden).length, 1);
    assert.equal(counter.querySelector('[data-total]').textContent, '₪' + data.items[0].price);
    store.emit('click');
    assert.ok(viewer.open);
    assert.equal(image.src, data.id + '-site');
    close.emit('click');
    assert.equal(viewer.open, false);
    next();
    click(counter.querySelector('[data-qty="1"]'));
    click(counter.querySelectorAll('[data-dish]')[1]);
    next();
  }
});

for (const code of ['ar','en','he']) {
  test(code + ': the viewer wraps in reading order, supports zoom and preserves modified link clicks', () => {
    const { t, panels, screens, zoom, viewer, image } = boot(code);
    const forward = t.dir === 'rtl' ? 'ArrowLeft' : 'ArrowRight';
    const reverse = t.dir === 'rtl' ? 'ArrowRight' : 'ArrowLeft';
    for (const [i, panel] of panels.entries()) {
      screens[i].emit('click');
      assert.equal(screens[i].getAttribute('aria-pressed'), 'true');
      assert.equal(panels.filter(p => !p.hidden).length, 1);
      const shots = panel.querySelectorAll('[data-shot]');
      assert.equal(shots[0].emit('click', { ctrlKey: true }).defaultPrevented, undefined);
      assert.equal(shots[0].emit('click').defaultPrevented, true);
      assert.equal(image.src, shots[0].href);
      viewer.emit('keydown', { key: reverse });
      assert.equal(image.src, shots.at(-1).href);
      assert.equal(image.alt, t.screens[i].shots.at(-1).caption);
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
