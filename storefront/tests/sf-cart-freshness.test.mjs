import './support/ts-resolver.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { syntheticV4Envelope } from './support/content-envelope.mjs';
import { withWelcomeMedia } from './support/welcome-envelope.mjs';

const { WEB_ORDER_ORIGIN } = await import('../src/orders/index.ts');
const { readCurrentMenu } = await import('../src/cart/readCurrentMenu.ts');
const { unpackFlowCatalog } = await import('../src/ui/storefront/checkout/flowCatalog.ts');

test('checkout reads only the public menu for this slug, uncached and without the order or customer', async t => {
  const config = {
    STOREFRONT_SOURCE: 'live',
    STOREFRONT_SUPABASE_URL: WEB_ORDER_ORIGIN,
    STOREFRONT_SUPABASE_ANON_KEY: 'synthetic-key-for-the-test-only',
  };
  const original = globalThis.fetch;
  for (const [name, value] of Object.entries(config)) {
    const previous = process.env[name];
    process.env[name] = value;
    t.after(() => {
      if (previous === undefined) delete process.env[name];
      else process.env[name] = previous;
    });
  }
  const menu = { ...withWelcomeMedia(syntheticV4Envelope()), delivery_zones: [] };
  const slug = menu.restaurant.slug;
  const calls = [];
  globalThis.fetch = async (url, init) => {
    calls.push({ url, method: init.method, body: JSON.parse(init.body), cache: init.cache });
    return Response.json(menu);
  };
  t.after(() => { globalThis.fetch = original; });
  for (const bad of [null, {}, '../another-store', '', 'a/b']) assert.equal(await readCurrentMenu(bad), null);
  assert.equal(calls.length, 0);
  const initial = await readCurrentMenu(slug);
  assert.equal(initial.menuVersion, menu.menu_version);
  assert.ok(!JSON.stringify(initial).includes(config.STOREFRONT_SUPABASE_ANON_KEY));
  const price = unpackFlowCatalog(initial.catalog).items[0].priceMinor;
  menu.items[0].base_price_minor += 100;
  const second = await readCurrentMenu(slug);
  assert.equal(second.menuVersion, initial.menuVersion);
  assert.equal(unpackFlowCatalog(second.catalog).items[0].priceMinor, price + 100);
  assert.deepEqual(calls, Array(2).fill({
    url: config.STOREFRONT_SUPABASE_URL + '/rest/v1/rpc/storefront_menu_v13',
    method: 'POST', body: { p_slug: slug }, cache: 'no-store',
  }));
  assert.equal(await readCurrentMenu('other-store'), null);
  globalThis.fetch = async () => { throw new Error('offline'); };
  assert.equal(await readCurrentMenu(slug), null);
  process.env.STOREFRONT_SOURCE = 'fixture';
  globalThis.fetch = async () => { calls.push('wrong mode'); };
  assert.equal(await readCurrentMenu(slug), null);
  assert.equal(calls.length, 3);
});
