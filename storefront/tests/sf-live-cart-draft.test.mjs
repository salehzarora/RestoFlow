import './support/ts-resolver.mjs';
import assert from 'node:assert/strict';
import { test } from 'node:test';
const { writeLiveCartDraft, restoreLiveCart, forgetLiveCartDraft, markSubmittedLines, isSubmittedLine, settleSubmittedLines, LIVE_CART_TTL } = await import('../src/cart/liveCartDraft.ts');
const { summarise } = await import('../src/cart/cartModel.ts');

const { acknowledge, reviewCart } = await import('../src/cart/cartReview.ts');
const { stillReviewed } = await import('../src/cart/currentQuote.ts');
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

test('legacy lines survive reload without persisting order totals, contact, order notes or credentials', t => {
  const storage = tab(t);
  writeLiveCartDraft({ ...cart, customer: 'private', notes: 'private', status_token: 'private',
    lines: lines.map(line => ({ ...line, totalMinor: 5, customer: 'private' })) }, expires);
  const [text] = storage.values();
  assert.doesNotMatch(text, /private|totalMinor|customer|status_token/);
  const result = restore({ now: now + 1 });
  assert.equal(result.notice, 'restored');
  assert.equal(result.expiresAt, expires);
  assert.deepEqual(JSON.parse(JSON.stringify(result.cart.lines.map(({ seen, ...line }) => line))), cart.lines);
  assert.deepEqual(reviewCart(result.cart, items, groups).issues.map(i => i.kind), ['review']);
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
  const moved = restore({ version: '5.123' });
  assert.equal(moved.cart.lines.length, 2);
  assert.equal(reviewCart(moved.cart, items, groups).issues[0].kind, 'profile');
  assert.equal(restore({ held: moved, version: '5.124' }).cart.lines[0].seen.profile, '4');
  assert.equal(storage.size, 1);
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

test('malformed or duplicate records are rejected individually, independent of the published menu', t => {
  const storage = tab(t);
  for (const invalid of [
    { qty: 0 }, { qty: 21 }, { itemId: '../other' }, { selections: null }, { selections: { bad: [42] } },
    { selections: { extras: [''] } }, { selections: { extras: Array(21).fill('cheese') } },
    { note: 'a'.repeat(141) }, { lineId: lines[0].lineId },
  ]) {
    writeLiveCartDraft({ ...cart, lines: [lines[0], { ...lines[1], ...invalid }] }, expires);
    const restored = restore();
    assert.equal(restored.notice, 'adjusted');
    assert.deepEqual(restored.cart.lines.map(line => line.lineId), ['line-1']);
    assert.equal(JSON.parse([...storage.values()][0]).lines.length, 1);
  }
});

test('a stale tab retains unavailable meals and choices until edited or removed, even when all are blocked', t => {
  const storage = tab(t);
  writeLiveCartDraft(acknowledge(cart, items, groups), expires);
  for (const [menu, options, kinds, priced] of [
    [[], groups, ['unavailable', 'unavailable'], 0],
    [[{ ...items[0], soldOut: true }], groups, ['unavailable', 'unavailable'], 0],
    [items, [{ ...groups[0], allowQuantity: false }], ['options'], 1],
    [items, [{ ...groups[0], options: [] }], ['options', 'options'], 0],
    [[{ ...items[0], groupIds: [] }], [], ['options', 'options'], 0],
    [items, [{ ...groups[0], min: 2 }], ['options', 'options'], 0],
  ]) {
    const draft = restore({ items: menu, groups: options });
    const { issues, pricedState } = reviewCart(draft.cart, menu, options);
    assert.deepEqual(issues.map(i => i.kind), kinds);
    assert.equal(issues[0].name, 'Burger');
    assert.equal(pricedState.lines.length, priced);
    assert.equal(draft.cart.lines.length, 2);
    assert.equal(draft.cart.lines[0].note, lines[0].note);
    assert.deepEqual(draft.cart.lines[0].selections.extras, lines[0].selections.extras);
    assert.equal(storage.size, 1);
  }
  assert.deepEqual(reviewCart(restore().cart, items, groups).issues, []);
});

test('price changes include repeated extras and persist through a stale route, new add and reload', t => {
  tab(t);
  const prices = [{ ...groups[0], options: [{ ...groups[0].options[0], priceDeltaMinor: 100 }] }];
  writeLiveCartDraft(acknowledge(cart, items, groups), expires);
  const newer = restore({ version: '4.555', groups: prices });
  const older = restore({ version: '4.123', held: newer });
  assert.deepEqual(reviewCart(older.cart, items, groups).issues, []);
  const reloaded = restore({ held: older, groups: prices });
  const added = acknowledge({ ...reloaded.cart, lines: [...reloaded.cart.lines, { ...lines[1], lineId: 'new' }] }, items, prices, 'new');
  writeLiveCartDraft(added, expires);
  const current = restore({ groups: prices }).cart;
  assert.deepEqual(reviewCart(current, items, prices).issues.map(i => [i.previous, i.current]), [[1100, 1200], [1050, 1100]]);
  const confirmed = acknowledge(current, items, prices);
  writeLiveCartDraft(confirmed, expires);
  assert.deepEqual(reviewCart(restore().cart, items, prices).issues, []);
  const lower = [{ ...items[0], priceMinor: 950 }];
  assert.equal(reviewCart(confirmed, lower, prices).issues[0].current, 1150);
  assert.equal(summarise(confirmed, lower, prices).subtotalMinor, 4400);
});

test('an unrelated revision is harmless, a possible branch switch needs explicit consent even after editing', t => {
  tab(t);
  writeLiveCartDraft(acknowledge(cart, items, groups), expires);
  const same = restore({ version: '4.777' }).cart;
  assert.deepEqual(reviewCart(same, [...items, { ...items[0], id: 'added' }], groups).issues, []);
  const newer = restore({ version: '5.111' }).cart;
  const edited = acknowledge(newer, items, groups, 'line-2');
  assert.deepEqual(reviewCart(edited, items, groups).issues.map(i => i.kind), ['profile']);
  assert.deepEqual(reviewCart(acknowledge(edited, items, groups), items, groups).issues, []);
});

test('a renamed selected option or a changed kitchen instruction requires confirmation, even at the same price', t => {
  tab(t);
  writeLiveCartDraft(acknowledge(cart, items, groups), expires);
  const saved = restore().cart;
  for (const group of [{ ...groups[0], options: [{ ...groups[0].options[0], name: 'صلصة' }] },
    { ...groups[0], removal: true }]) {
    const changed = reviewCart(saved, items, [group]);
    assert.equal(changed.issues.length, 2);
    assert.equal(changed.issues[0].kind, 'review');
    assert.deepEqual(changed.issues[0].line.seen.optionLabels, ['جبنة']);
    const approved = acknowledge(saved, items, [group]);
    assert.deepEqual(reviewCart(approved, items, [group]).issues, []);
  }
});

test('the pre-send check compares the full fresh quote even within a single revision', () => {
  const state = acknowledge({ ...cart, lines: [lines[0]] }, items, groups);
  const order = { items: [{ menu_item_id: 'burger', quantity: 2, modifiers: [{ modifier_option_id: 'cheese', quantity: 2 }] }] };
  const reviewed = { profile_version: '4', lines: [{ base_minor: 1000, option_minor: [50], line_total_minor: 2200 }],
    subtotal_minor: 2200, tax_total_minor: 0, grand_total_minor: 2200 };
  const menu = { menuVersion: '4.123', items, groups, zones: [], taxRateBp: 0, state: 'open',
    tenant: { orderingEnabled: true, pickupEnabled: true, deliveryEnabled: true } };
  const check = (patch) => stillReviewed({ ...menu, ...patch }, state, order, reviewed);
  assert.equal(check({}), true);
  assert.equal(check({ menuVersion: '4.124' }), true);
  for (const patch of [{ menuVersion: '5.123' }, { items: [] }, { state: 'paused' }, { groups: [] },
    { items: [{ ...items[0], soldOut: true }] }, { items: [{ ...items[0], priceMinor: 999 }] },
    { groups: [{ ...groups[0], options: [{ ...groups[0].options[0], name: 'Different' }] }] },
    { taxRateBp: 1800 }, { tenant: { ...menu.tenant, pickupEnabled: false } },
    { items: [{ ...items[0], priceMinor: 900 }], groups: [{ ...groups[0], options: [{ ...groups[0].options[0], priceDeltaMinor: 100 }] }] },
  ]) assert.equal(check(patch), false);
  const delivery = { ...order, delivery: { zone_id: 'near' } };
  const { profile_version, lines: quoted, subtotal_minor, tax_total_minor } = reviewed;
  const receipt = { delivery_fee_minor: 500, profile_version, lines: quoted, subtotal_minor, tax_total_minor, grand_total_minor: 2700 };
  const send = feeMinor => stillReviewed({ ...menu, zones: [{ id: 'near', feeMinor, minimumMinor: 0 }] }, state, delivery, receipt);
  assert.equal(send(500), true);
  assert.equal(send(600), false);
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
