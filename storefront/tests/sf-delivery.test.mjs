import './support/ts-resolver.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { syntheticV4Envelope } from './support/content-envelope.mjs';
import { withWelcomeMedia } from './support/welcome-envelope.mjs';
import { identity, result, response, order, memoryStorage, testCrypto, NOW } from './sf-web-orders-fixtures.mjs';
import { createHandler } from '../../supabase/functions/web-order-submit/handler.mjs';

const { decodeStorefrontMenuV13 } = await import('../src/source/live/decodeDelivery.ts');
const { decodeStorefrontMenuV12 } = await import('../src/source/live/decodeWelcomeVideo.ts');
const { fetchStorefrontMenu } = await import('../src/source/live/client.ts');
const { adaptStorefront } = await import('../src/source/live/adapter.ts');
const { buildQuote, quoteKey } = await import('../src/money/quote.ts');
const { validateCheckout } = await import('../src/ui/storefront/checkout/validation.ts');
const { EMPTY_DRAFT } = await import('../src/ui/storefront/checkout/draft.ts');
const { displayedQuote } = await import('../src/orders/displayedQuote.ts');
const { reviewedQuote } = await import('../src/orders/priceConsent.ts');
const { createOrderController, createOrderTransport, decodeOrderResponse, normalizeWebOrder, orderFromCart, WEB_ORDER_ORIGIN: origin } = await import('../src/orders/index.ts');

const area = {
  id: 'aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa', name: 'Test area', fee_minor: 1000, minimum_minor: 5000,
  free_from_minor: 15000, transit_minutes: 20,
};
const address = { zone_id: area.id, address: 'Test street 14', instructions: 'Second floor' };
const menu = () => ({
  ...withWelcomeMedia(syntheticV4Envelope()), delivery_zones: [area],
  service: { state: 'open', ordering_enabled: true, pickup_enabled: false, delivery_enabled: true },
});
const live = adaptStorefront(decodeStorefrontMenuV13(menu()), origin);
const zone = live.zones[0];
const customer = order().customer;
const item = { id: order().items[0].menu_item_id, priceMinor: 5000, groupIds: [] };
function inputs(qty = 2) {
  const line = { itemId: item.id, qty, selections: {}, lineId: 'a', note: '' };
  return { source: 'live', cart: { slug: identity().slug, menuVersion: '3.42', lines: [line] },
    service: 'delivery', zone, taxRateBp: 1800, items: [item], groups: [] };
}
const request = orderFromCart(inputs().cart, customer, '', address);
const quote = buildQuote(inputs());
const display = displayedQuote(request,
  [{ item, line: inputs().cart.lines[0], totalMinor: 10000, groups: [] }], quote, '3.42');
const totals = { currency_code: 'ILS', subtotal_minor: 10000, tax_total_minor: 0, delivery_fee_minor: 1000, grand_total_minor: 11000 };
const courier = phase => result(phase === 'pending' ? 'pending' : 'accepted', { totals, delivery: { phase, transit_minutes: 20 } });

test('v13 zones are public, exact, bounded and scoped to an open, admitted service', () => {
  const raw = menu();
  assert.equal(live.view.tenant.service.orderingEnabled, true);
  assert.equal(live.view.tenant.service.pickupEnabled, false);
  assert.equal(live.view.tenant.service.deliveryFromMinor, 1000);
  assert.equal(zone.freeFromMinor, 15000);
  assert.throws(() => decodeStorefrontMenuV12(raw));
  for (const delivery_zones of [null, [], [area, area], ...[
    { private_address: 'private' }, { id: 'wrong' }, { name: ' ' }, { name: 'x'.repeat(61) }, { fee_minor: -1 },
    { minimum_minor: 0.2 }, { free_from_minor: 100 }, { transit_minutes: 0 }, { transit_minutes: 241 },
  ].map(change => [{ ...area, ...change }])]) {
    assert.throws(() => decodeStorefrontMenuV13({ ...raw, delivery_zones }));
  }
  for (const change of [{ state: 'paused' }, { ordering_enabled: false }, { delivery_enabled: false }]) {
    assert.throws(() => decodeStorefrontMenuV13({ ...raw, service: { ...raw.service, ...change } }));
  }
});

test('only an exact missing v13 RPC falls back to pickup with the original deadline', async () => {
  const oldFetch = globalThis.fetch;
  const cfg = { url: origin, anonKey: 'synthetic-publishable-key' };
  const legacy = withWelcomeMedia(syntheticV4Envelope());
  const missing = { code: 'PGRST202', message: 'Could not find the function public.storefront_menu_v13(p_slug) in the schema cache' };
  try {
    const calls = [];
    globalThis.fetch = async (url, init) => {
      calls.push([url, init]);
      return calls.length === 1 ? Response.json(missing, { status: 404 }) : Response.json(legacy);
    };
    const fallback = await fetchStorefrontMenu('sf-synth-a', cfg);
    assert.equal(fallback.service.delivery_enabled, false);
    assert.equal(calls.length, 2);
    assert.equal(calls[0][1], calls[1][1]);
    for (const [status, body] of [[404, { ...missing, message: 'unrelated' }], [403, missing], [200, legacy]]) {
      let count = 0;
      globalThis.fetch = async () => { count++; return Response.json(body, { status }); };
      await assert.rejects(fetchStorefrontMenu('sf-synth-a', cfg));
      assert.equal(count, 1);
    }
  } finally { globalThis.fetch = oldFetch; }
});

test('live delivery is tax-inclusive, uses item subtotal for thresholds and keeps pickup unchanged', () => {
  assert.equal(quote.subtotalMinor, 10000);
  assert.equal(quote.taxMinor, 0);
  assert.equal(quote.totalMinor, 11000);
  assert.equal(buildQuote(inputs(1)).orderable, true);
  const short = { ...inputs(1), zone: { ...zone, minimumMinor: 5100 } };
  assert.equal(buildQuote(short).shortfallMinor, 100);
  assert.equal(buildQuote(short).orderable, false);
  const free = buildQuote(inputs(3));
  assert.equal(free.feeApplies, true);
  assert.equal(free.feeMinor, 0);
  assert.equal(free.totalMinor, 15000);
  assert.equal(buildQuote({ ...inputs(), service: 'pickup' }).totalMinor, 11800);
  assert.notEqual(quoteKey(inputs()), quoteKey({ ...inputs(), zone: { ...zone, feeMinor: 500 } }));
  assert.equal(display.delivery_fee_minor, 1000);
  for (const patch of [{ delivery_fee_minor: undefined }, { delivery_fee_minor: 999 }, { tax_total_minor: 100, grand_total_minor: 11100 }]) {
    assert.throws(() => reviewedQuote({ ...display, ...patch }, request));
  }
  assert.throws(() => reviewedQuote(display, orderFromCart(inputs().cart, customer)));
});

test('area, handoff and instructions are validated separately from the kitchen note and omitted on pickup', () => {
  const draft = { ...EMPTY_DRAFT, service: 'delivery', fullName: customer.name, phone: customer.phone,
    zoneId: area.id, street: address.address, deliveryNotes: address.instructions };
  const check = change => validateCheckout({ ...draft, ...change }, quote, { delivery: true, pickup: true }, true);
  assert.equal(check({}).ok, true);
  for (const patch of [{ zoneId: 'wrong' }, { street: ' a ' }, { street: 'x'.repeat(241) },
    { deliveryNotes: 'x'.repeat(141) }, { street: 'test\u202e' }, { deliveryNotes: 'door\nbell' }]) assert.equal(check(patch).ok, false);
  assert.deepEqual(request.delivery, address);
  assert.equal(request.notes, '');
  assert.ok(!Object.hasOwn(orderFromCart(inputs().cart, customer), 'delivery'));
  assert.throws(() => normalizeWebOrder({ ...request, delivery: { ...address, fee_minor: 0 } }));
  assert.throws(() => normalizeWebOrder({ ...request, delivery: { ...address, address: ' ' } }));
});

test('the real Edge handlers recover a lost delivery reply without another write or persisted address', async () => {
  const rpc = [];
  let phase = 'pending';
  const backend = createHandler({
    getEnv: key => ({ WEB_ORDERS_ENABLED: 'true', SUPABASE_URL: 'https://synthetic-project.supabase.co', SUPABASE_SERVICE_ROLE_KEY: 'synthetic-service' })[key],
    fetchImpl: async (url, init) => {
      rpc.push({ name: url.split('/').at(-1), body: JSON.parse(init.body) });
      return Response.json(courier(phase));
    },
  });
  const storage = memoryStorage();
  const browser = { slug: identity().slug, origin, storage, now: () => NOW, cryptoImpl: testCrypto(),
    fetchImpl: async (url, init) => {
      const reply = await backend(new Request(url, init));
      if (JSON.parse(init.body).action === 'submit') throw new Error('lost reply');
      return reply;
    } };
  const first = createOrderController(browser);
  assert.equal((await first.submit(request, display)).result?.delivery.phase, 'pending');
  assert.deepEqual(rpc.map(r => r.name), ['submit_web_delivery_request', 'get_web_order_request_status_v4']);
  assert.equal(JSON.stringify(rpc[1].body).includes(address.address), false);
  assert.equal(JSON.stringify([...storage.map]).includes(address.address), false);
  const recovered = createOrderController(browser);
  phase = 'preparing';
  assert.equal((await recovered.recover()).result.delivery.phase, 'preparing');
  for (phase of ['ready', 'out_for_delivery', 'delivered']) {
    const next = await recovered.refresh();
    assert.equal(next.result.delivery.phase, phase);
    assert.equal(next.result.totals.grand_total_minor, 11000);
  }
  phase = 'preparing';
  assert.equal((await recovered.refresh()).result.delivery.phase, 'delivered');
  assert.equal(rpc.filter(r => r.name.startsWith('submit')).length, 1);
});

test('a delivery fee change requires confirmation, including a change to free delivery', async () => {
  const newPrice = { ...display, delivery_fee_minor: 0, grand_total_minor: 10000 };
  const t = createOrderTransport({ origin, fetchImpl: async () => response({
    ok: false, error: 'price_changed', request_id: identity().request_id, quote: newPrice,
  }, 409) });
  await assert.rejects(t.submit(identity(), request));
  assert.deepEqual(await t.submit(identity(), request, display), { kind: 'price_changed', quote: newPrice });
  const read = body => decodeOrderResponse(body, 200, identity(), 'status', '2');
  for (const status of ['rejected', 'expired']) assert.equal(read(result(status, { totals })).kind, 'known');
  assert.equal(read(courier('failed')).result.delivery.phase, 'failed');
  for (const malformed of [
    result('accepted', { totals }), courier('unknown'), { ...courier('preparing'), status: 'pending' },
    { ...courier('ready'), totals: { ...totals, tax_total_minor: 20, grand_total_minor: 11020 } },
    { ...courier('ready'), delivery: { ...courier('ready').delivery, address: 'private' } },
  ]) assert.throws(() => read(malformed));
});

test('a legacy Edge can reject the status opt-in once, with no downgrade of the v2 header or write retry', async () => {
  const calls = [];
  const t = createOrderTransport({ origin, fetchImpl: async (url, init) => {
    calls.push(init);
    return calls.length === 1 ? response({ ok: false, error: 'invalid_request' }, 400) : response(result('accepted'));
  } });
  assert.equal((await t.status(identity())).result.status, 'accepted');
  assert.deepEqual(JSON.parse(calls[1].body), { action: 'status', include_delivery: true, ...identity() });
  assert.equal(calls[0].signal, calls[1].signal);
  assert.deepEqual(calls[0].headers, calls[1].headers);
});
