import './support/ts-resolver.mjs';
import assert from 'node:assert/strict';
import test from 'node:test';
import { NOW, SLUG, REQUEST_ID, memoryStorage, testCrypto, order, result, response } from './sf-web-orders-fixtures.mjs';
const { createOrderController, WEB_ORDER_ORIGIN, normalizeWebOrder } = await import('../src/orders/index.ts');
const { reviewedQuote } = await import('../src/orders/priceConsent.ts');
const { displayedQuote } = await import('../src/orders/displayedQuote.ts');
const shown = () => ({ profile_version: '3', lines: [{ base_minor: 200, option_minor: [100], line_total_minor: 1000 }], subtotal_minor: 1000, tax_total_minor: 180, grand_total_minor: 1180 });
const revised = () => ({ ...shown(), lines: [{ base_minor: 350, option_minor: [50], line_total_minor: 1000 }] });
const changed = (quote) => response({ ok: false, error: 'price_changed', request_id: REQUEST_ID, quote }, 409);
function setup(fetchImpl) {
  const storage = memoryStorage();
  return { storage, ctrl: createOrderController({ slug: SLUG, origin: WEB_ORDER_ORIGIN, storage, now: () => NOW, cryptoImpl: testCrypto(), fetchImpl }) };
}
test('price consent binds a full order and displayed catalog, including repeated extras and offsetting changes', async () => {
  const calls = [];
  const { ctrl, storage } = setup(async (_url, init) => {
    const body = JSON.parse(init.body); calls.push(body);
    return calls.length === 1 ? changed(revised()) : response(result());
  });
  const payload = normalizeWebOrder(order()), initial = shown();
  const mismatch = await ctrl.submit(payload, initial);
  assert.equal(mismatch.phase, 'price_changed'); assert.equal(storage.map.size, 0);
  assert.equal(ctrl.priceChangeFor(normalizeWebOrder(order({ notes: 'changed' })), initial), null);
  assert.equal(ctrl.priceChangeFor(payload, { ...initial, profile_version: '4' }), null);
  const offer = ctrl.priceChangeFor(payload, initial);
  assert.deepEqual(offer, { previous: initial, current: revised() });
  await ctrl.retry(); await ctrl.refresh();
  assert.equal(calls.length, 1);
  assert.equal((await ctrl.submit(payload, offer.current)).phase, 'status');
  assert.deepEqual(calls.map((call) => call.reviewed_quote), [shown(), revised()]);
});
test('a second price change is shown relative to the most recent explicit approval', async () => {
  const second = { ...revised(), tax_total_minor: 100, grand_total_minor: 1100 };
  let writes = 0;
  const { ctrl } = setup(async () => changed(++writes === 1 ? revised() : second));
  const payload = normalizeWebOrder(order());
  await ctrl.submit(payload, shown()); await ctrl.submit(payload, revised());
  assert.deepEqual(ctrl.priceChangeFor(payload, shown()), { previous: revised(), current: second });
  assert.equal(writes, 2);
});
test('uncertain guarded submit reconciles and explicit retry keeps the exact original consent', async () => {
  const calls = [], input = shown();
  const { ctrl } = setup(async (_url, init) => {
    const body = JSON.parse(init.body); calls.push(body);
    if (calls.length === 1) throw Error('offline');
    if (body.action === 'status') return response({ ok: false, error: 'not_found' }, 404);
    return changed(revised());
  });
  assert.equal((await ctrl.submit(order(), input)).phase, 'not_found'); input.lines[0].base_minor = 1;
  assert.equal((await ctrl.retry()).phase, 'price_changed');
  assert.deepEqual(calls.map((body) => body.action), ['submit', 'status', 'status', 'submit']);
  assert.deepEqual(calls[0], calls[3]); assert.deepEqual(calls[0].reviewed_quote, shown());
  assert.ok(ctrl.priceChangeFor(normalizeWebOrder(order()), shown()));
});
test('malformed or wrong-scope correction is uncertain and never unlocks a blind write', async () => {
  for (const invalid of [{ ...revised(), profile_version: '4' }, { ...revised(), grand_total_minor: 1 }, { ...revised(), private_field: 'invalid' }]) {
    const actions = [];
    const { ctrl } = setup(async (_url, init) => {
      const { action } = JSON.parse(init.body); actions.push(action);
      return action === 'submit' ? changed(invalid) : response(result());
    });
    assert.equal((await ctrl.submit(order(), shown())).phase, 'status');
    assert.deepEqual(actions, ['submit', 'status']);
  }
});
test('display assertion follows the canonical option order, repeated quantities and visible line total', () => {
  const payload = normalizeWebOrder(order());
  const [{ menu_item_id, modifiers }] = payload.items;
  const lines = [{ item: { id: menu_item_id, priceMinor: 200 }, line: { qty: 2, lineId: 'line-a' }, groups: [{ options: [{ id: modifiers[0].modifier_option_id, priceDeltaMinor: 100 }] }], totalMinor: 1000 }];
  const quote = { service: 'pickup', lines: [{ lineId: 'line-a' }], subtotalMinor: 1000, taxMinor: 180, totalMinor: 1180 };
  assert.deepEqual(displayedQuote(payload, lines, quote, '3.123'), shown());
  assert.throws(() => displayedQuote(payload, lines, { ...quote, lines: [{ lineId: 'different' }] }, '3.123'));
  assert.throws(() => reviewedQuote({ ...shown(), lines: [{ base_minor: 200, option_minor: [300], line_total_minor: 1000 }] }, payload));
});
