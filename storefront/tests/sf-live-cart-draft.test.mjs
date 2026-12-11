import './support/ts-resolver.mjs';
import assert from 'node:assert/strict';
import { test } from 'node:test';
const { writeLiveCartDraft, restoreLiveCart, forgetLiveCartDraft, markSubmittedLines, isSubmittedLine, settleSubmittedLines, LIVE_CART_TTL } = await import('../src/cart/liveCartDraft.ts');
const { summarise } = await import('../src/cart/cartModel.ts');

const slug = 'sf-browser-burger';
const now = 1770000000000;
const expires = now + LIVE_CART_TTL;
const groups = [{ id: 'extras', single: false, required: true, allowQuantity: true, maxQuantity: 3,
  options: [{ id: 'cheese', name: 'جبنة', priceDeltaMinor: 50 }] }];
const items = [{ id: 'burger', name: 'Burger', priceMinor: 1000, groupIds: ['extras'], soldOut: false }];
const lines = [
  { lineId: 'line-1', itemId: 'burger', qty: 2, selections: { extras: ['cheese', 'cheese'] }, note: 'بدون بصل' },
  { lineId: 'line-2', itemId: 'burger', qty: 1, selections: { extras: ['cheese'] }, note: 'בלי מלח' },
];
const cart = { schema: 1, slug, menuVersion: '4.123', lines };
function tab(t) {
  const values = new Map();
  globalThis.window = { sessionStorage: {
    getItem: key => values.get(key) ?? null,
    setItem: (key, value) => values.set(key, value),
    removeItem: key => values.delete(key),
  } };
  t.after(() => { delete globalThis.window; });
  return values;
}
const restore = (args = {}) => restoreLiveCart(slug, args.version ?? cart.menuVersion, args.items ?? items, args.groups ?? groups, args.held ?? null, args.now ?? now);

test('only a matching confirmed request retires its lines once across reloads', t => {
  tab(t);
  writeLiveCartDraft(cart, expires);
  assert.equal(markSubmittedLines(slug, 'request-a', ['line-1']), true);
  assert.equal(isSubmittedLine(slug, 'line-1'), true);
  assert.equal(isSubmittedLine(slug, 'line-2'), false);
  assert.deepEqual(settleSubmittedLines('other-slug', 'request-a', true), []);
  assert.deepEqual(settleSubmittedLines(slug, 'old-request', true), []);
  assert.deepEqual(restore().cart.lines.map(line => line.lineId), ['line-1', 'line-2']);
  assert.deepEqual(settleSubmittedLines(slug, 'request-a', true), ['line-1']);
  assert.deepEqual(settleSubmittedLines(slug, 'request-a', true), []);
  assert.deepEqual(restore().cart.lines.map(line => line.lineId), ['line-2']);
  markSubmittedLines(slug, 'request-b', ['line-2']);
  settleSubmittedLines(slug, 'request-b', false);
  assert.equal(isSubmittedLine(slug, 'line-2'), false);
  assert.deepEqual(restore().cart.lines.map(line => line.lineId), ['line-2']);
});

test('each customized line survives a document reload, without storing prices, contact, order notes or credentials', t => {
  const storage = tab(t);
  writeLiveCartDraft({ ...cart, customer: 'private', notes: 'private', status_token: 'private',
    lines: lines.map(line => ({ ...line, totalMinor: 5, customer: 'private' })) }, expires);
  const [text] = storage.values();
  assert.doesNotMatch(text, /private|totalMinor|customer|status_token/);
  const result = restore({ now: now + 1 });
  assert.equal(result.notice, 'restored');
  assert.equal(result.expiresAt, expires);
  assert.deepEqual(JSON.parse(JSON.stringify(result.cart)), cart);
  const updatedItems = [{ ...items[0], priceMinor: 2000 }];
  const next = restore({ version: '4.456', items: updatedItems, now: now + 2 });
  assert.equal(next.notice, 'adjusted');
  assert.equal(summarise(next.cart, updatedItems, groups).subtotalMinor, 6250);
  assert.equal(next.expiresAt, expires);
  forgetLiveCartDraft(slug);
  assert.equal(restore().cart.lines.length, 0);
});

test('tenant isolation, serving-profile changes and expiry are checked before menu matching', t => {
  const storage = tab(t);
  writeLiveCartDraft(cart, expires);
  assert.equal(restoreLiveCart('another-cafe', cart.menuVersion, items, groups, null, now).cart.lines.length, 0);
  assert.equal(restore({ version: '5.123' }).cart.lines.length, 0);
  assert.equal(storage.size, 0);
  for (const invalidExpiry of [now, expires + 1, 'unbounded']) {
    writeLiveCartDraft(cart, invalidExpiry);
    assert.equal(restore().cart.lines.length, 0);
    assert.equal(storage.size, 0);
  }
  for (const patch of [{ schema: 2 }, { slug: 'other' }, { menuVersion: 'unscoped' }]) {
    writeLiveCartDraft(cart, expires);
    const [key] = storage.keys();
    storage.set(key, JSON.stringify({ ...cart, expiresAt: expires, ...patch }));
    assert.equal(restore().cart.lines.length, 0);
    assert.equal(storage.size, 0);
  }
});

test('removed or invalid item customizations are dropped individually with notification', t => {
  const storage = tab(t);
  for (const invalid of [
    { qty: 0 }, { qty: 21 }, { itemId: 'retired' }, { selections: {} }, { selections: { other: [] } },
    { selections: { extras: ['retired'] } }, { selections: { extras: Array(4).fill('cheese') } },
    { note: 'a'.repeat(141) }, { lineId: lines[0].lineId },
  ]) {
    writeLiveCartDraft({ ...cart, lines: [lines[0], { ...lines[1], ...invalid }] }, expires);
    const restored = restore();
    assert.equal(restored.notice, 'adjusted');
    assert.deepEqual(restored.cart.lines.map(line => line.lineId), ['line-1']);
    assert.equal(JSON.parse([...storage.values()][0]).lines.length, 1);
  }
  writeLiveCartDraft(cart, expires);
  assert.deepEqual(restore({ groups: [{ ...groups[0], allowQuantity: false }] }).cart.lines.map(line => line.lineId), ['line-2']);
  writeLiveCartDraft(cart, expires);
  assert.equal(restore({ items: [{ ...items[0], soldOut: true }] }).cart.lines.length, 0);
  assert.equal(storage.size, 0);
});

test('the active in-memory cart works when browser storage is unavailable', t => {
  tab(t);
  Object.defineProperty(window, 'sessionStorage', { get() { throw Error('denied'); } });
  assert.doesNotThrow(() => writeLiveCartDraft(cart, expires));
  assert.equal(restore().cart.lines.length, 0);
  const held = { cart, expiresAt: expires, notice: null };
  assert.equal(restore({ held }).cart.lines.length, 2);
  assert.equal(restore({ held, now: expires }).cart.lines.length, 0);
});
