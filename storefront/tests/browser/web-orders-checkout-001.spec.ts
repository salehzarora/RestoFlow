/** Synthetic-only real Chromium evidence; run through verify-web-orders-checkout.mjs. */
import { test, expect, type BrowserContext, type Page } from '@playwright/test';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { brotliCompressSync, constants } from 'node:zlib';
import { SYNTH_IDS } from '../support/envelope.mjs';
import type { AcceptanceEta, DeliveryDetails, DeliveryPhase, ReviewedQuote } from '../../src/orders/contract';
import { orderMessages } from '../../src/i18n/orders';
import { storefrontMessages } from '../../src/i18n/storefront';

const BASE = process.env.SF_WEB_ORDER_BASE ?? '';
const RUN = process.env.SF_WEB_ORDER_RUN_DIR ?? '';
const ORIGINAL = process.env.SF_WEB_ORDER_ORIGINAL ?? '';
const APP = process.env.SF_WEB_ORDER_APP_DIR ?? '';
const ORIGIN = 'https://oqmevrndtivqxgyvcmwy.supabase.co';
const EDGE = `${ORIGIN}/functions/v1/web-order-submit`;
const TTL = 86_400_000;
const PHONE = '+972501234567';
const LOCAL_PHONE = '050 123 4567';
const PHONE_CASES = [
  { input: LOCAL_PHONE, canonical: PHONE },
  { input: '03-234-5678', canonical: '+97232345678' },
  { input: '+447700900123', canonical: '+447700900123' },
];
const NAME = 'Synthetic Browser Guest';
const ITEM_NOTES = ['First line בלי בצל بدون بصل', 'Second line extra onion'];
const ORDER_NOTE = 'Synthetic pickup note ملاحظة הערה';
const TOTALS = { currency_code: 'ILS', subtotal_minor: 12345, tax_total_minor: 2222, grand_total_minor: 14567 };
const PUBLIC_REASONS = { ar: 'الصنف غير متوفر <img src=x onerror="alert(1)">', he: 'הפריט אזל <img src=x onerror="alert(1)">', en: 'Item unavailable <img src=x onerror="alert(1)">' };
type State = 'pending' | 'accepted' | 'rejected' | 'expired';
type RequestBody = { include_pickup?: true; include_delivery?: true; reviewed_quote?: ReviewedQuote; action: 'submit' | 'status'; slug: string; request_id: string; status_token: string; order?: { delivery?: DeliveryDetails; order_type: string; customer: { name: string; phone: string }; items: { menu_item_id: string; quantity: number; modifiers: { modifier_option_id: string; quantity: number }[]; notes?: string }[]; notes: string } };
type Entry = { body: RequestBody; state: State; expires: string; customerReason?: string; eta?: AcceptanceEta };
type JsAsset = { path: string; rawBytes: number; brotliBytes: number };
const jsSizes = new Map<string, JsAsset>();
const jsBudgets = new Map<string, { route: string; rawBytes: number; brotliBytes: number; assets: JsAsset[] }>();

/** Measure actual initial script + script/modulepreload URL union, per asset. */
function recordInitialJs(html: string, route: string) {
  const urls = new Set<string>();
  for (const match of html.matchAll(/<(script|link)\b[^>]*>/gi)) {
    const attributes: Record<string, string> = {};
    for (const attribute of match[0].matchAll(/([a-zA-Z][\w:-]*)\s*=\s*(?:"([^"]*)"|'([^']*)')/g)) attributes[attribute[1].toLowerCase()] = attribute[2] ?? attribute[3];
    if (match[1].toLowerCase() === 'script' && attributes.src) urls.add(attributes.src);
    if (match[1].toLowerCase() === 'link' && attributes.href) {
      const relations = (attributes.rel ?? '').toLowerCase().split(/\s+/);
      if (relations.includes('modulepreload') || (relations.includes('preload') && attributes.as?.toLowerCase() === 'script')) urls.add(attributes.href);
    }
  }
  const staticRoot = path.resolve(APP, '.next/static');
  const assets = [...urls].sort().map((url) => {
    const parsed = new URL(url, BASE);
    expect(parsed.origin).toBe(BASE);
    expect(parsed.pathname.startsWith('/_next/static/') && parsed.pathname.endsWith('.js')).toBe(true);
    const relative = decodeURIComponent(parsed.pathname.slice('/_next/static/'.length));
    const filename = path.resolve(staticRoot, relative);
    expect(filename.startsWith(staticRoot + path.sep)).toBe(true);
    let asset = jsSizes.get(parsed.pathname);
    if (!asset) {
      const bytes = readFileSync(filename);
      asset = { path: parsed.pathname, rawBytes: bytes.length, brotliBytes: brotliCompressSync(bytes, { params: { [constants.BROTLI_PARAM_MODE]: constants.BROTLI_MODE_TEXT, [constants.BROTLI_PARAM_QUALITY]: 11 } }).length };
      jsSizes.set(parsed.pathname, asset);
    }
    return asset;
  });
  const row = { route, rawBytes: assets.reduce((sum, asset) => sum + asset.rawBytes, 0), brotliBytes: assets.reduce((sum, asset) => sum + asset.brotliBytes, 0), assets };
  jsBudgets.set(route, row);
  writeFileSync(path.join(RUN, 'live-js-budgets.json'), JSON.stringify({ source: 'live', productionAdmissionSourceUnchanged: true, method: 'unique initial script src + link script/modulepreload URL union; CSS/fonts/speculative prefetch excluded', brotli: { mode: 'TEXT', quality: 11, perAsset: true, modelledCompression: true }, limits: { rawBytes: 690000, brotliBytes: 200000 }, routes: [...jsBudgets.values()].sort((a, b) => a.route.localeCompare(b.route)) }, null, 2) + '\n');
  expect(assets.length, `${route}: initial JS measurement must be nonempty`).toBeGreaterThan(0);
  expect(row.rawBytes, `${route}: complete initial JS URL union`).toBeLessThanOrEqual(690000);
  expect(row.brotliBytes, `${route}: per-asset Brotli quality 11`).toBeLessThanOrEqual(200000);
}

function root(locale: string) { return locale === 'ar' ? '' : `/${locale}`; }
function routeFor(locale: string, slug: string, leaf: string) { return `${root(locale)}/s/${slug}/${leaf}`; }

/** No raw capability is emitted to evidence files or user-visible diagnostics. */
async function offlineEdge(context: BrowserContext, page: Page, initial: 'normal' | 'lost-commit' | 'lost-commit-offline' | 'disconnect-on-commit' | 'missing' | 'unavailable' | 'price-change' = 'normal') {
  let pickupPhase: 'preparing' | 'ready' | 'picked_up' | 'cancelled' = 'preparing';
  const ledger = new Map<string, Entry>();
  const submissions: RequestBody[] = [];
  const actions: { action: string; slug: string; requestId: string }[] = [];
  const remote: string[] = [];
  const pageErrors: string[] = [];
  let mode = initial;
  let writes = 0;
  let phase: DeliveryPhase = 'pending';
  page.on('pageerror', (error) => pageErrors.push(error.message));
  await context.route('**/*', async (route) => {
    const request = route.request();
    const url = request.url();
    if (url.startsWith(`${BASE}/`)) { await route.continue(); return; }
    if (url !== EDGE) { remote.push(new URL(url).origin); await route.abort('blockedbyclient'); return; }
    const versionHeader = 'x-bizbot-order-response-version';
    const cors: Record<string, string> = {
      'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store, max-age=0',
      'Access-Control-Allow-Origin': BASE, 'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': `content-type, ${versionHeader}`,
      'Access-Control-Expose-Headers': versionHeader,
    };
    if (request.method() === 'OPTIONS') { await route.fulfill({ status: 204, headers: cors }); return; }
    expect(request.method()).toBe('POST');
    const headers = request.headers();
    expect(headers.authorization).toBeUndefined(); expect(headers.apikey).toBeUndefined(); expect(headers.cookie).toBeUndefined(); expect(headers.referer).toBeUndefined();
    const body = request.postDataJSON() as RequestBody;
    if (body.action === 'status' && headers[versionHeader] !== undefined) {
      expect(body.include_delivery).toBe(true);
      expect(body.include_pickup).toBe(true);
      expect(headers[versionHeader]).toBe('2');
      cors[versionHeader] = '2';
    } else {
      expect(headers[versionHeader]).toBeUndefined();
    }
    expect(Object.keys(body).sort()).toEqual((body.action === 'submit' ? ['action', 'slug', 'request_id', 'status_token', 'order', 'reviewed_quote'] : ['action', 'slug', 'request_id', 'status_token', ...(headers[versionHeader] ? ['include_delivery','include_pickup'] : [])]).sort());
    expect(/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(body.slug)).toBe(true);
    expect(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(body.request_id)).toBe(true);
    expect(/^[A-Za-z0-9_-]{42}[AEIMQUYcgkosw048]$/.test(body.status_token)).toBe(true);
    actions.push({ action: body.action, slug: body.slug, requestId: body.request_id });
    const key = `${body.slug}:${body.request_id}`;
    if (body.action === 'submit') {
      writes++; submissions.push(body);
      if (mode === 'price-change' && writes === 1) {
        const shown = body.reviewed_quote!;
        const quote = { ...shown, lines: shown.lines.map((line) => ({
          ...line, base_minor: line.base_minor + 200, option_minor: [line.option_minor[0], line.option_minor[1] - 100],
        })) };
        await route.fulfill({ status: 409, headers: cors, body: JSON.stringify({ ok: false, error: 'price_changed', request_id: body.request_id, quote }) });
        return;
      }
      if ((mode === 'missing' || mode === 'unavailable') && writes === 1) { await route.abort('failed'); return; }
      if (!ledger.has(key)) ledger.set(key, { body, state: 'pending', expires: new Date(Date.now() + 900_000).toISOString() });
      if (mode === 'disconnect-on-commit' && writes === 1) {
        // Lose the whole network before the client can fetch its receipt route.
        await context.setOffline(true);
        await route.abort('internetdisconnected');
        return;
      }
      if ((mode === 'lost-commit' || mode === 'lost-commit-offline') && writes === 1) { await route.abort('failed'); return; }
    }
    if (body.action === 'status' && (mode === 'lost-commit-offline' || mode === 'disconnect-on-commit')) { await route.abort('internetdisconnected'); return; }
    if (body.action === 'status' && mode === 'unavailable') { await route.fulfill({ status: 503, headers: cors, body: JSON.stringify({ ok: false, error: 'unavailable' }) }); return; }
    const entry = ledger.get(key);
    if (!entry || entry.body.status_token !== body.status_token) { await route.fulfill({ status: 404, headers: cors, body: JSON.stringify({ ok: false, error: 'not_found' }) }); return; }
    const delivery = entry.body.order?.delivery;
    const totals = delivery ? { currency_code: 'ILS', subtotal_minor: 4000, tax_total_minor: 0, delivery_fee_minor: 1000, grand_total_minor: 5000 } : TOTALS;
    const showEta = entry.state === 'accepted' && entry.eta && cors[versionHeader] === '2';
    await route.fulfill({ status: 200, headers: cors, body: JSON.stringify({ ok: true, request_id: body.request_id, status: entry.state, expires_at: entry.expires, totals, ...(delivery ? { delivery: { phase, transit_minutes: 15 } } : entry.state === 'accepted' && body.include_pickup ? { pickup: { phase: pickupPhase } } : {}), replayed: body.action === 'status' || writes > 1, ...(showEta ? { acceptance_eta: entry.eta } : {}), ...(entry.state === 'rejected' && entry.customerReason !== undefined ? { customer_rejection_reason: entry.customerReason } : {}) }) });
  });
  return {
    ledger, submissions, actions, remote, pageErrors,
    get writes() { return writes; },
    setPickupPhase(value: typeof pickupPhase) { pickupPhase = value; },
    setDeliveryPhase(value: DeliveryPhase) { phase = value; },
    setMode(value: typeof mode) { mode = value; },
    setState(value: State, customerReason?: string) { for (const entry of ledger.values()) { entry.state = value; entry.customerReason = customerReason; } },
    acceptWithEta(order: RequestBody, minutes: number, acceptedAt: number) {
      const entry = ledger.get(`${order.slug}:${order.request_id}`);
      if (!entry) throw new Error('Missing synthetic order');
      entry.state = 'accepted';
      entry.eta = { preparation_minutes: minutes, accepted_at: new Date(acceptedAt).toISOString(), ready_at: new Date(acceptedAt + minutes * 60_000).toISOString(), timezone: 'Asia/Jerusalem' };
    },
  };
}

type ViewportWidths = { document: number; viewport: number };
declare global {
  interface Window { sfTestFirstPaintWidths: Promise<ViewportWidths> }
}

// Capture each document's first painted layout, even when an assertion runs later.
// Chromium can expose partially styled DOM geometry before any pixels are painted.
test.beforeEach(async ({ context }) => {
  await context.addInitScript(() => {
    window.sfTestFirstPaintWidths = new Promise(resolve => {
      const observer = new PerformanceObserver(entries => {
        if (!entries.getEntriesByName('first-contentful-paint').length) return;
        resolve({ document: document.documentElement.scrollWidth, viewport: window.innerWidth });
        observer.disconnect();
      });
      observer.observe({ type: 'paint', buffered: true });
    });
  });
});

async function assertPage(page: Page, locale: string) {
  await expect(page.locator('html')).toHaveAttribute('lang', locale);
  await expect(page.locator('html')).toHaveAttribute('dir', locale === 'en' ? 'ltr' : 'rtl');
  const firstPaint = await page.evaluate(() => window.sfTestFirstPaintWidths);
  expect(firstPaint.document, 'document width at first contentful paint').toBeLessThanOrEqual(firstPaint.viewport + 1);
  const settled = await page.evaluate(async () => {
    await document.fonts.ready;
    return { document: document.documentElement.scrollWidth, viewport: window.innerWidth };
  });
  expect(settled.document, 'document width after fonts settle').toBeLessThanOrEqual(settled.viewport + 1);
}
/** Inspect the target only. Browser tests must never open the system dialer. */
async function assertPublicContact(page: Page, locale: 'ar' | 'he' | 'en', raw = '052-000-0000', href = 'tel:0520000000') {
  const menu = new URL(page.url()).pathname.endsWith('/menu');
  const label = storefrontMessages(locale).callRestaurant;
  await expect(page.locator('[data-sf-restaurant-contact], a[href^="tel:"]')).toHaveCount(menu ? 2 : 1);
  if (menu) {
    const shortcut = page.locator('header [data-sf-restaurant-contact]');
    await expect(shortcut).toHaveAttribute('href', href);
    await expect(shortcut).toHaveAttribute('aria-label', label);
    if (await page.evaluate(() => matchMedia('(min-width: 901px)').matches)) {
      await expect(shortcut).toHaveAccessibleName(label);
      await shortcut.click({ trial: true });
      const box = await shortcut.boundingBox();
      expect(box?.width).toBeGreaterThanOrEqual(44);
      expect(box?.height).toBeGreaterThanOrEqual(44);
    } else {
      await expect(shortcut).toBeHidden();
    }
  }
  const contact = page.locator(menu ? '[data-sf-module="service"] [data-sf-restaurant-contact]' : '[data-sf-restaurant-contact]');
  await expect(contact).toHaveCount(1);
  await expect(contact).toBeVisible();
  await expect(contact).toHaveAttribute('href', href);
  await expect(contact).toHaveAccessibleName(`${label} ${raw}`);
  await expect(contact.locator('[dir="ltr"]')).toHaveText(raw);
  const box = await contact.boundingBox();
  expect(box?.width).toBeGreaterThanOrEqual(44); expect(box?.height).toBeGreaterThanOrEqual(44);
}
async function picture(page: Page, filename: string) {
  const dir = path.join(RUN, 'screenshots'); mkdirSync(dir, { recursive: true });
  await page.screenshot({ path: path.join(dir, filename), fullPage: true, animations: 'disabled' });
}
async function addLine(page: Page, note: string, itemQuantity = 1, optionQuantity = 1) {
  await page.locator(`[data-sf-item="${SYNTH_IDS.burger}"]`).first().click();
  const sheet = page.locator('[data-sf-sheet="product"]'); await expect(sheet).toBeVisible();
  await sheet.getByRole('radio', { name: /Synth Classic/ }).click();
  await sheet.getByRole('checkbox', { name: /Synth Cheese/ }).click();
  const option = sheet.locator(`[data-sf-modifier-quantity="${SYNTH_IDS.cheese}"]`);
  for (let quantity = 1; quantity < optionQuantity; quantity++) await option.locator('button').nth(1).click();
  for (let quantity = 1; quantity < itemQuantity; quantity++) await sheet.locator('[data-sf-step="inc"]').click();
  await sheet.locator('textarea').fill(note);
  await sheet.locator('[data-sf-cta="product"]').click();
  await expect(sheet).toHaveCount(0);
}
async function prepare(page: Page, locale: 'ar' | 'he' | 'en', slug: string, twoLines = true, phone = LOCAL_PHONE) {
  const document = await page.goto(routeFor(locale, slug, 'menu'), { waitUntil: 'networkidle' });
  expect(document?.status()).toBe(200);
  expect(document?.headers()['content-security-policy']).toContain(`connect-src 'self' ${ORIGIN};`);
  recordInitialJs(await document!.text(), routeFor(locale, slug, 'menu'));
  await assertPage(page, locale);
  await addLine(page, ITEM_NOTES[0], 2, 2);
  if (twoLines) await addLine(page, ITEM_NOTES[1]);
  const dock = page.locator('[data-sf-dock-cta="cart"]');
  if (await dock.isVisible()) {
    await dock.click(); await expect(page.locator('[data-sf-cta="cart-checkout"]')).toBeVisible();
    await page.locator('[data-sf-cta="cart-checkout"]').click();
  } else {
    await page.locator('[data-sf-cart-trigger]').click();
    const checkout = page.getByRole('dialog').locator('[data-sf-aside-cta="checkout"]');
    await expect(checkout).toBeVisible();
    await checkout.click();
  }
  await expect(page.locator('[data-sf-web-order="details"]')).toBeVisible();
  await expect(page.locator('[data-sf-address]')).toHaveCount(0);
  await page.locator('[data-sf-field="fullName"]').fill(NAME);
  await expect(page.locator('[data-sf-field="phone"]')).not.toHaveAttribute('placeholder');
  await expect(page.locator('[data-sf-field="phone"]')).not.toHaveAttribute('aria-describedby');
  await expect(page.locator('[data-sf-phone-error], [data-sf-phone-help]')).toHaveCount(0);
  await page.locator('[data-sf-field="phone"]').fill('050123456');
  await expect(page.locator('[data-sf-cta="to-review"]')).toHaveAttribute('aria-disabled', 'true');
  // The aria-disabled CTA intentionally remains keyboard-activatable to explain errors.
  await page.locator('[data-sf-cta="to-review"]').press('Enter');
  await expect(page.locator('[data-sf-field="phone"]')).toHaveAttribute('aria-invalid', 'true');
  await expect(page.locator('[data-sf-phone-error]')).toHaveText(orderMessages(locale).phoneError);
  await expect(page.locator('[data-sf-field="phone"]')).toBeFocused();
  await expect(page.locator('[data-sf-field="phone"]')).toHaveAttribute('aria-describedby', 'sf-co-phone-error');
  await page.locator('[data-sf-field="phone"]').fill(phone);
  await expect(page.locator('[data-sf-phone-error]')).toHaveCount(0);
  await expect(page.locator('[data-sf-field="phone"]')).not.toHaveAttribute('aria-describedby');
  await page.locator('[data-sf-field="orderNotes"]').fill(ORDER_NOTE);
  await page.locator('[data-sf-cta="to-review"]').click();
  await expect(page.locator('[data-sf-web-order="review"]')).toBeVisible();
  await expect(page.locator('[data-sf-block="contact"]')).toContainText(phone);
  await page.locator('[data-sf-edit="contact"]').click();
  await expect(page.locator('[data-sf-field="phone"]')).toHaveValue(phone);
  await page.locator('[data-sf-cta="to-review"]').click();
  await expect(page.locator('[data-sf-web-order="review"]')).toBeVisible();
  await expect(page.locator('[data-sf-block="contact"]')).toContainText(phone);
  await expect(page.locator('[data-sf-item-note]')).toHaveText(twoLines ? ITEM_NOTES : [ITEM_NOTES[0]]);
  await expect(page.locator('[data-sf-order-notes]')).toContainText(ORDER_NOTE);
  await expect(page.locator('[data-sf-banner="truth-notice"]')).toBeVisible();
  // A direct server document has its own initial dependency graph; a soft
  // navigation's existing DOM scripts are not a substitute for this measurement.
  const directReview = await page.context().request.get(routeFor(locale, slug, 'review'));
  expect(directReview.status()).toBe(200);
  recordInitialJs(await directReview.text(), routeFor(locale, slug, 'review'));
}
function assertPayload(body: RequestBody, twoLines = true, phone = PHONE) {
  expect(body.order?.order_type).toBe('takeaway');
  expect(body.order?.customer).toEqual({ name: NAME, phone });
  expect(body.order?.notes).toBe(ORDER_NOTE);
  expect(body.order?.items.map((item) => ({ id: item.menu_item_id, quantity: item.quantity, notes: item.notes, modifiers: item.modifiers }))).toEqual([
    { id: SYNTH_IDS.burger, quantity: 2, notes: ITEM_NOTES[0], modifiers: [{ modifier_option_id: SYNTH_IDS.classic, quantity: 1 }, { modifier_option_id: SYNTH_IDS.cheese, quantity: 2 }] },
    ...(twoLines ? [{ id: SYNTH_IDS.burger, quantity: 1, notes: ITEM_NOTES[1], modifiers: [{ modifier_option_id: SYNTH_IDS.classic, quantity: 1 }, { modifier_option_id: SYNTH_IDS.cheese, quantity: 1 }] }] : []),
  ]);
  expect(Object.keys(body.order ?? {}).sort()).toEqual(['customer', 'items', 'notes', 'order_type']);
}
async function assertPrivateStorage(page: Page, slug: string) {
  const stored = await page.evaluate((owner) => ({ local: Object.entries(localStorage), session: Object.entries(sessionStorage), cookies: document.cookie, url: location.href, owner }), slug);
  expect(stored.local).toEqual([]); expect(stored.cookies).toBe('');
  const recovery = stored.session.find(([key]) => key === `bizbot:web-order:${slug}`);
  expect(recovery).toBeDefined();
  const value = JSON.parse(recovery![1]);
  expect(Object.keys(value).sort()).toEqual(['slug', 'request_id', 'status_token', 'created_at', 'expires_at'].sort());
  expect(value.slug).toBe(slug); expect(value.expires_at - value.created_at).toBe(TTL);
  expect(stored.url.includes(value.status_token)).toBe(false); expect(stored.url.includes(value.request_id)).toBe(false);
  for (const [, content] of [...stored.local, ...stored.session]) {
    expect(content.includes(NAME)).toBe(false); expect(content.includes(PHONE)).toBe(false); expect(content.includes(ITEM_NOTES[0])).toBe(false); expect(content.includes(ORDER_NOTE)).toBe(false); expect(content.includes(SYNTH_IDS.burger)).toBe(false);
  }
  for (const value of PHONE_CASES.flatMap(({ input, canonical }) => [input, canonical])) {
    expect(stored.url.includes(value) || stored.url.includes(encodeURIComponent(value))).toBe(false);
    for (const [, content] of [...stored.local, ...stored.session]) expect(content.includes(value)).toBe(false);
  }
}

test.beforeAll(() => {
  expect(BASE).toMatch(/^http:\/\/127\.0\.0\.1:\d+$/);
  expect(RUN && APP && ORIGINAL).toBeTruthy();
  const admissionSource = readFileSync(path.join(ORIGINAL, 'src/source/live/ordering.ts'), 'utf8');
  expect(readFileSync(path.join(APP, 'src/source/live/ordering.ts'), 'utf8')).toBe(admissionSource);
  expect(admissionSource).not.toContain('LIVE_PICKUP_ROLLOUT_SLUG');
});

for (const locale of ['ar', 'he', 'en'] as const) {
  test(`${locale}: mobile delivery keeps the selected area, inclusive fee and private handoff through tracking`, async ({ page, context }) => {
    const edge = await offlineEdge(context, page);
    const slug = 'sf-browser-delivery-' + locale;
    await page.setViewportSize({ width: { ar: 360, he: 320, en: 390 }[locale], height: 790 });
    await page.goto(routeFor(locale, slug, 'menu'), { waitUntil: 'networkidle' });
    await page.locator('[data-sf-delivery-picker]').click();
    await page.locator('[data-sf-zone]').first().click();
    await page.locator(`[data-sf-item="${SYNTH_IDS.burger}"]`).first().click();
    const sheet = page.locator('[data-sf-sheet="product"]');
    await sheet.getByRole('radio', { name: /Synth Classic/ }).click();
    await sheet.locator('[data-sf-cta="product"]').click();
    await page.locator('[data-sf-dock-cta="cart"]').click();
    await expect(page.locator('[data-sf-fee-row]')).toBeVisible();
    await page.locator('[data-sf-cta="cart-checkout"]').click();
    await expect(page.locator('[data-sf-address]')).toBeVisible();
    await page.locator('[data-sf-field="fullName"]').fill(NAME);
    await page.locator('[data-sf-field="phone"]').fill(LOCAL_PHONE);
    const areas = page.locator('[data-sf-field="zoneId"]');
    await areas.selectOption({ index: 2 });
    await page.locator('[data-sf-field="street"]').fill('Private QA address');
    await page.locator('[data-sf-field="deliveryNotes"]').fill('Private QA directions');
    await expect(page.locator('[data-sf-cta="to-review"]')).toHaveAttribute('aria-disabled', 'true');
    await areas.selectOption({ index: 1 });
    await page.locator('[data-sf-cta="to-review"]').click();
    await expect(page.locator('[data-sf-block="receive"]')).toContainText('Private QA address');
    await assertPage(page, locale);
    await page.locator('[data-sf-cta="send"]').click();
    await expect(page.locator('[data-sf-delivery-phase="pending"]')).toBeVisible();
    const sent = edge.submissions[0];
    expect(sent.reviewed_quote).toMatchObject({ subtotal_minor: 4000, delivery_fee_minor: 1000, tax_total_minor: 0, grand_total_minor: 5000 });
    expect(sent.order?.delivery).toEqual({ zone_id: 'aaaaaaa1-0000-4000-8000-000000000001', address: 'Private QA address', instructions: 'Private QA directions' });
    expect(sent.order?.notes).toBe('');
    edge.acceptWithEta(sent, 15, Date.now());
    edge.setDeliveryPhase('out_for_delivery');
    await page.locator('[data-sf-status-action="refresh"]').click();
    await expect(page.locator('[data-sf-delivery-phase="out_for_delivery"] [data-sf-order-remaining]')).toBeVisible();
    edge.setDeliveryPhase('delivered');
    await page.locator('[data-sf-status-action="refresh"]').click();
    await expect(page.locator('[data-sf-delivery-phase]')).toHaveCount(0);
    await assertPrivateStorage(page, slug);
    expect(await page.evaluate(() => JSON.stringify([sessionStorage, localStorage, history.state, location.href]).includes('Private QA'))).toBe(false);
    expect(edge.writes).toBe(1);
    expect(edge.pageErrors).toEqual([]);
  });

  test(`${locale}: direct welcome, search, cart, contact, payment and tracking pages fit the initial JS budget`, async ({ request }) => {
    for (const suffix of ['', '/search', '/cart', '/checkout', '/payment', '/track']) {
      const route = `${root(locale)}/s/sf-browser-direct${suffix}`;
      const response = await request.get(new URL(route, BASE).href);
      expect(response.status(), route).toBe(200);
      recordInitialJs(await response.text(), route);
    }
  });

  test(`${locale}: public restaurant contact stays tenant-scoped and absent or unsafe numbers are not callable`, async ({ page, context }) => {
    const edge = await offlineEdge(context, page);
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(routeFor(locale, `sf-browser-${locale}-contact-a`, 'menu'), { waitUntil: 'networkidle' });
    await assertPublicContact(page, locale);
    await page.goto(routeFor(locale, `sf-browser-${locale}-contact-b`, 'menu'), { waitUntil: 'networkidle' });
    await assertPublicContact(page, locale, '+447700900123', 'tel:+447700900123');
    for (const suffix of ['contact-empty', 'contact-invalid']) {
      await page.goto(routeFor(locale, `sf-browser-${locale}-${suffix}`, 'menu'), { waitUntil: 'networkidle' });
      await expect(page.locator('[data-sf-restaurant-contact], a[href^="tel:"]')).toHaveCount(0);
    }
    expect(edge.writes).toBe(0); expect(edge.remote).toEqual([]); expect(edge.pageErrors).toEqual([]);
  });
  test(`${locale}: published Home content stays text and header controls never overlap at phone/tablet/desktop widths`, async ({ page, context }) => {
    const edge = await offlineEdge(context, page);
    const headline = 'عنوان المطعم כותרת Restaurant <img src=x onerror=alert(1)> '.repeat(2).slice(0, 120);
    const subline = 'تفاصيل المطعم פרטים Restaurant details '.repeat(5).slice(0, 180);
    for (const width of [360, 390, 430, 834, 1280]) {
      await page.setViewportSize({ width, height: 844 });
      // Enter each welcome screen as a new visitor, then follow the normal menu link.
      const owner = `sf-browser-${locale}-${width}-home`;
      const welcome = `${root(locale)}/s/${owner}`;
      await page.goto(welcome, { waitUntil: 'networkidle' });
      await assertPage(page, locale);
      const intro = page.locator('[data-sf-screen="intro"]');
      const hero = intro.locator('[data-sf-module="hero"]');
      await expect(hero.locator('h1')).toHaveAccessibleName(headline);
      await expect(hero.locator('h1')).toHaveText(headline);
      await expect(hero.locator('h1 + p')).toHaveText(subline);
      await expect(hero.locator('img[src="x"],script')).toHaveCount(0);
      const geometry = await intro.evaluate((screen) => {
        const rect = (element: Element) => {
          const { left, right, top, bottom, width, height } = element.getBoundingClientRect();
          return { left, right, top, bottom, width, height };
        };
        const header = screen.querySelector('header')!;
        const brand = header.querySelector('[class*="lockup"]')!;
        const controls = header.querySelectorAll('summary, a[aria-label]');
        const copy = screen.querySelector('[data-sf-hero-copy]')!;
        return { header: rect(header), brand: rect(brand), copy: rect(copy), controls: [...controls].map(rect) };
      });
      expect(geometry.controls).toHaveLength(2);
      const noOverlap = (a: typeof geometry.brand, b: typeof geometry.brand) => a.right <= b.left + 1 || b.right <= a.left + 1;
      for (const control of geometry.controls) {
        expect(control.width).toBeGreaterThanOrEqual(44);
        expect(control.height).toBeGreaterThanOrEqual(44);
        expect(noOverlap(control, geometry.brand), `${width}px: header control must not overlap the restaurant name`).toBe(true);
      }
      expect(noOverlap(geometry.controls[0], geometry.controls[1])).toBe(true);
      expect(geometry.copy.top, `${width}px: long copy must remain below the header`).toBeGreaterThanOrEqual(geometry.header.bottom);
      await picture(page, `${locale}-${width}-welcome-content.png`);
      await hero.getByRole('link', { name: storefrontMessages(locale).explore }).click();
      await expect(page).toHaveURL(`${BASE}${routeFor(locale, owner, 'menu')}`);
      await assertPage(page, locale);
      await assertPublicContact(page, locale);
      await expect(page.locator('[data-sf-module="hero"][data-sf-hero-mode="editorial"]')).toHaveCount(0);
      const announcement = page.locator('[data-sf-module="announce"]');
      await expect(announcement).toContainText('إعلان הודעה Announcement <script>alert(1)</script>');
      await expect(announcement.locator('script')).toHaveCount(0);
      await picture(page, `${locale}-${width}-home-content.png`);
    }
    // No cart or decision action is needed to prove Home rendering.
    expect(edge.writes).toBe(0); expect(edge.remote).toEqual([]); expect(edge.pageErrors).toEqual([]);
    await page.setViewportSize({ width: 360, height: 844 });
    await page.goto(routeFor(locale, `sf-browser-${locale}-unbroken-home`, 'menu'), { waitUntil: 'networkidle' });
    await assertPage(page, locale);
    const announcement = page.locator('[data-sf-module="announce"] > [dir="auto"]');
    await expect(announcement).toHaveText('x'.repeat(240));
    expect(await announcement.evaluate((element) => element.scrollWidth <= element.clientWidth + 1), 'valid unbroken announcement must fit its text column').toBe(true);
    await page.goto(routeFor(locale, `sf-browser-${locale}-fallback`, 'menu'), { waitUntil: 'networkidle' });
    await expect(page.locator('[data-sf-module="announce"]')).toHaveCount(0);
    await expect(page.locator('[data-sf-module="hero"][data-sf-hero-mode="editorial"]')).toHaveCount(0);
    await page.goto(`${root(locale)}/s/sf-browser-${locale}-welcome-fallback`, { waitUntil: 'networkidle' });
    const fallback = page.locator('[data-sf-screen="intro"] [data-sf-module="hero"]');
    await expect(fallback.locator('h1')).toHaveText('Offline checkout verification');
    await expect(fallback.locator('h1 + p')).toHaveCount(0);
    expect(await page.content()).not.toContain(headline);
  });
  for (const [index, width] of [390, 1024, 1440].entries()) {
    const terminal = (['accepted', 'rejected', 'expired'] as const)[index];
    test(`${locale} ${width}px: quantity + distinct notes → pending → ${terminal} → status reload`, async ({ page, context }) => {
      await page.setViewportSize({ width, height: 900 });
      const edge = await offlineEdge(context, page);
      const slug = `sf-browser-${locale}-${width}`;
      await prepare(page, locale, slug, true, PHONE_CASES[index].input);
      await assertPage(page, locale); await picture(page, `${locale}-${width}-review.png`);
      await page.locator('[data-sf-cta="send"]').click();
      await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
      await assertPublicContact(page, locale);
      expect(edge.writes).toBe(1); expect(edge.ledger.size).toBe(1); assertPayload(edge.submissions[0], true, PHONE_CASES[index].canonical);
      await expect(page.locator('[data-sf-server-totals]')).toContainText('₪145.67');
      await expect(page.locator('[data-sf-status-action="order-again"]')).toHaveCount(0);
      await assertPrivateStorage(page, slug); await picture(page, `${locale}-${width}-pending.png`);
      edge.setState(terminal, terminal === 'rejected' ? PUBLIC_REASONS[locale] : undefined);
      await page.locator('[data-sf-status-action="refresh"]').click();
      await expect(page.locator(`[data-sf-live-status="${terminal}"]`)).toBeVisible();
      await expect(page.locator('[data-sf-order-remaining]')).toHaveCount(0);
      await assertPublicContact(page, locale);
      const publicReason = page.locator('[data-sf-customer-rejection-reason]');
      if (terminal === 'rejected') {
        await expect(publicReason).toHaveText(`${orderMessages(locale).rejectionReasonLabel} ${PUBLIC_REASONS[locale]}`);
        await expect(publicReason.locator('img,script,iframe')).toHaveCount(0);
        await expect(publicReason.locator('span[dir="auto"]')).toHaveText(PUBLIC_REASONS[locale]);
      } else await expect(publicReason).toHaveCount(0);
      await page.reload({ waitUntil: 'networkidle' });
      await expect(page.locator(`[data-sf-live-status="${terminal}"]`)).toBeVisible();
      await assertPublicContact(page, locale);
      if (terminal === 'rejected') {
        await expect(publicReason).toHaveText(`${orderMessages(locale).rejectionReasonLabel} ${PUBLIC_REASONS[locale]}`);
        const storage = await page.evaluate(() => [...Object.values(localStorage), ...Object.values(sessionStorage)]);
        expect(storage.some((value) => value.includes(PUBLIC_REASONS[locale]))).toBe(false);
      }
      await expect(page).toHaveURL(`${BASE}${routeFor(locale, slug, 'track')}`);
      expect(edge.writes).toBe(1); expect(edge.ledger.size).toBe(1); expect(edge.actions.filter((action) => action.action === 'status').length).toBeLessThan(10);
      await assertPrivateStorage(page, slug); await assertPage(page, locale); await picture(page, `${locale}-${width}-${terminal}-reloaded.png`);
      edge.setMode('unavailable');
      await page.locator('[data-sf-status-action="refresh"]').click();
      await expect(page.locator('[data-sf-banner="status-unavailable"]')).toBeVisible();
      await assertPublicContact(page, locale);
      edge.setMode('normal');
      await page.locator('[data-sf-status-action="refresh"]').click();
      await page.locator('[data-sf-status-action="order-again"]').click();
      await expect(page).toHaveURL(`${BASE}${routeFor(locale, slug, 'menu')}`);
      expect(await page.evaluate((owner) => sessionStorage.getItem(`bizbot:web-order:${owner}`), slug)).toBeNull();
      expect(edge.remote).toEqual([]); expect(edge.pageErrors).toEqual([]);
    });
  }
}

for (const state of ['rejected', 'expired'] as const) {
  test(`browse after ${state} keeps a new cart across reload and visits to the previous order`, async ({ page, context }) => {
    const slug = `sf-browser-browse-after-${state}`;
    const menu = routeFor('ar', slug, 'menu');
    const tracking = routeFor('ar', slug, 'track');
    const nextNote = 'وجبة جديدة بدون مخلل';
    await page.setViewportSize({ width: 390, height: 844 });
    const edge = await offlineEdge(context, page);
    await prepare(page, 'ar', slug, false);
    await page.locator('[data-sf-cta="send"]').click();
    await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
    const receipt = page.locator(`[data-sf-live-status="${state}"]`);
    const browse = page.getByRole('link', { name: storefrontMessages('ar').browseMenu });
    await browse.click();
    await expect(page).toHaveURL(BASE + menu);
    const active = page.locator('[data-sf-active-order-dock]');
    await expect(active).toHaveAttribute('data-status', 'pending');
    edge.setState(state);
    await expect(active).toBeHidden({ timeout: 18_000 });
    await addLine(page, nextNote);
    const openCart = page.locator('[data-sf-dock-cta="cart"]');
    await openCart.click();
    const lines = page.locator('[data-sf-cart-line]');
    const assertNewCart = async () => {
      await expect(page).toHaveURL(BASE + routeFor('ar', slug, 'cart'));
      await expect(lines).toHaveCount(1);
      await expect(lines).toContainText([nextNote]);
      await expect(lines).not.toContainText(ITEM_NOTES[0]);
    };
    await assertNewCart();
    await page.reload({ waitUntil: 'networkidle' });
    await assertNewCart();
    await page.goto(menu);
    const track = page.locator('[data-sf-track-order]');
    await expect(track).toHaveAttribute('href', tracking);
    await track.click();
    await expect(page).toHaveURL(BASE + tracking);
    await expect(receipt).toBeVisible();
    await browse.click();
    await openCart.click();
    await assertNewCart();
    expect(edge.writes).toBe(1);
    expect(edge.ledger.size).toBe(1);

    if (state === 'rejected') {
      // A replacement exists only after an explicit confirmation of the new basket.
      await page.locator('[data-sf-cta="cart-checkout"]').click();
      await page.locator('[data-sf-field="fullName"]').fill(NAME);
      await page.locator('[data-sf-field="phone"]').fill(LOCAL_PHONE);
      await page.locator('[data-sf-cta="to-review"]').click();
      await expect(page.locator('[data-sf-item-note]')).toHaveText([nextNote]);
      expect(edge.writes).toBe(1);
      await page.locator('[data-sf-cta="send"]').click();
      await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
      expect(edge.writes).toBe(2);
      expect(edge.ledger.size).toBe(2);
      expect(edge.submissions[1].order?.items.map(item => item.notes)).toEqual([nextNote]);
    }
    expect(edge.remote).toEqual([]);
    expect(edge.pageErrors).toEqual([]);
  });
}

test('an active order stays at the bottom while browsing and requires an explicit restart after acceptance', async ({ page, context }) => {
  const slug = 'sf-browser-active-pickup';
  const route = (leaf: string) => routeFor('en', slug, leaf);
  const dock = page.locator('[data-sf-active-order-dock]');
  const remaining = dock.locator('[data-sf-order-remaining]');
  const cartDock = page.locator('[data-sf-dock-cta="cart"]');
  const startAnother = page.locator('[data-sf-status-action="order-again"]');
  const browse = page.getByRole('link', { name: storefrontMessages('en').browseMenu });
  await page.setViewportSize({ width: 390, height: 844 });
  const edge = await offlineEdge(context, page);
  await prepare(page, 'en', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  await expect(startAnother).toHaveCount(0);
  await browse.click();
  await expect(dock).toHaveAttribute('data-status', 'pending');
  await expect(dock).toHaveAttribute('href', route('track'));
  await expect(cartDock).toBeHidden();
  await expect(remaining).toHaveCount(0);
  await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
  await expect(dock).toBeInViewport({ ratio: 1 });
  const bottomGap = await dock.evaluate(element => window.innerHeight - element.getBoundingClientRect().bottom);
  expect(bottomGap).toBeLessThan(80);
  await page.screenshot({ path: path.join(RUN, 'screenshots', 'en-mobile-active-order-pending.png'), animations: 'disabled' });
  await dock.click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  await page.goBack();
  await expect(page).toHaveURL(BASE + route('menu'));
  await expect(dock).toHaveAttribute('data-status', 'pending');
  await page.reload({ waitUntil: 'networkidle' });
  await expect(dock).toHaveAttribute('data-status', 'pending');

  // A different restaurant and a newly opened tab cannot discover this tab's receipt.
  const otherTab = await context.newPage();
  await otherTab.goto(route('menu'), { waitUntil: 'networkidle' });
  await expect(otherTab.locator('[data-sf-active-order-dock]')).toHaveCount(0);
  await otherTab.close();
  await page.goto(routeFor('en', 'sf-browser-active-neighbour', 'menu'), { waitUntil: 'networkidle' });
  await expect(dock).toHaveCount(0);
  await page.goBack();
  await expect(dock).toHaveAttribute('data-status', 'pending');

  // A draft can be edited while browsing, but direct links cannot submit it.
  const secondMeal = 'Second pickup after explicit confirmation';
  await addLine(page, secondMeal);
  await expect(cartDock).toBeHidden();
  const expectLocked = async () => {
    await page.goto(route('review'));
    await expect(page).toHaveURL(BASE + route('cart'));
    await expect(page.locator('[data-sf-cart-line]')).toContainText(secondMeal);
    await expect(page.locator('[data-sf-cta="cart-checkout"]')).toHaveAttribute('aria-disabled', 'true');
    await expect(page.locator('[data-sf-cta="send"]')).toHaveCount(0);
    expect(edge.writes).toBe(1);
  };
  await expectLocked();
  await page.goto(route('menu'));
  await expect(dock).toHaveAttribute('data-status', 'pending');
  const acceptedAt = Date.now() - 6 * 60_000;
  edge.acceptWithEta(edge.submissions[0], 17, acceptedAt);
  // The menu itself must pick up restaurant acceptance, without opening the receipt.
  await expect(dock).toHaveAttribute('data-status', 'accepted', { timeout: 18_000 });
  await expect(remaining).toHaveText('About 11 min left');
  await expect(cartDock).toBeHidden();
  await page.screenshot({ path: path.join(RUN, 'screenshots', 'en-mobile-active-order-accepted.png'), animations: 'disabled' });
  await page.reload({ waitUntil: 'networkidle' });
  await expect(remaining).toHaveText('About 11 min left');
  await expectLocked();
  await page.locator('[data-sf-track-order]').click();
  await expect(page.locator('[data-sf-live-status="accepted"] [data-sf-order-remaining]')).toHaveText('About 11 min left');
  await expect(startAnother).toHaveAccessibleName('Add another order');
  await startAnother.click();
  await expect(page).toHaveURL(BASE + route('menu'));
  await expect(dock).toHaveCount(0);
  await cartDock.click();
  await page.locator('[data-sf-cta="cart-checkout"]').click();
  await page.locator('[data-sf-field="fullName"]').fill(NAME);
  await page.locator('[data-sf-field="phone"]').fill(PHONE);
  await page.locator('[data-sf-cta="to-review"]').click();
  expect(edge.writes).toBe(1);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  expect(edge.ledger.size).toBe(2);
  expect(edge.writes).toBe(2);
  expect(edge.submissions[1].order?.items.map(item => item.notes)).toEqual([secondMeal]);
  expect(edge.submissions[1].request_id !== edge.submissions[0].request_id).toBe(true);
  expect(edge.remote).toEqual([]);
  expect(edge.pageErrors).toEqual([]);
});

test('desktop search and menu keep an accepted order visible after its estimated pickup time', async ({ page, context }) => {
  const slug = 'sf-browser-pickup-elapsed';
  const route = (leaf: string) => routeFor('en', slug, leaf);
  const dock = page.locator('[data-sf-active-order-dock]');
  const edge = await offlineEdge(context, page);
  await page.setViewportSize({ width: 1280, height: 900 });
  await prepare(page, 'en', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  const now = Date.now();
  edge.acceptWithEta(edge.submissions[0], 5, now - 4 * 60_000);
  await page.clock.install({ time: new Date(now) });
  await page.goto(route('search'));
  await expect(dock).toHaveAttribute('data-status', 'accepted');
  await expect(dock).toBeInViewport({ ratio: 1 });
  const remaining = dock.locator('[data-sf-order-remaining]');
  await expect(remaining).toHaveText('About 1 min left');
  await page.clock.fastForward(61_000);
  await expect(remaining).toHaveText('Estimated pickup time reached');
  await page.goto(route('menu'));
  await expect(dock).toHaveAttribute('data-status', 'accepted');
  await expect(remaining).toHaveText('Estimated pickup time reached');
  await dock.click();
  await expect(page.locator('[data-sf-live-status="accepted"] [data-sf-order-remaining]')).toHaveText('Estimated pickup time reached');
  // Chromium automation disables the native back/forward cache. Recreate its
  // restore event after another document in this tab explicitly released the order.
  // Let this document finish its legitimate status read before counting requests
  // made by the restore. A warm route can paint the cached acceptance immediately.
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status="accepted"]')).toBeVisible();
  const actionsBeforeRestore = edge.actions.length;
  await page.evaluate(owner => {
    sessionStorage.removeItem(`bizbot:web-order:${owner}`);
    window.dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true }));
  }, slug);
  await expect(page.locator('[data-sf-live-status="idle"]')).toBeVisible();
  await expect(page.locator('[data-sf-order-remaining], [data-sf-status-action="order-again"]')).toHaveCount(0);
  expect(edge.actions).toHaveLength(actionsBeforeRestore);
  expect(edge.writes).toBe(1);
  expect(edge.ledger.size).toBe(1);
});

test('lost acknowledgement and offline status reads recover the same order on reconnect without resubmitting', async ({ page, context }) => {
  const slug = 'sf-browser-offline-after-commit';
  const secondNote = 'Second basket while restaurant status is unavailable';
  await page.setViewportSize({ width: 390, height: 844 });
  const edge = await offlineEdge(context, page, 'lost-commit-offline');
  await prepare(page, 'en', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="unknown"]')).toBeVisible();
  await expect(page.locator('[data-sf-status-action="retry-original"]')).toHaveCount(0);
  expect(edge.writes).toBe(1);
  expect(edge.ledger.size).toBe(1);

  await page.getByRole('link', { name: storefrontMessages('en').browseMenu }).click();
  const activeDock = page.locator('[data-sf-active-order-dock]');
  await expect(activeDock).toBeVisible();
  await addLine(page, secondNote);
  await expect(page.locator('[data-sf-dock-cta="cart"]')).toBeHidden();
  await page.goto(routeFor('en', slug, 'cart'));
  await expect(page.locator('[data-sf-cart-line]').filter({ hasText: secondNote })).toBeVisible();
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-cart-line]').filter({ hasText: secondNote })).toBeVisible();
  await page.goto(routeFor('en', slug, 'menu'));
  await activeDock.click();
  await expect(page.locator('[data-sf-live-status="unknown"]')).toBeVisible();

  // The server committed the first write. A real browser online transition
  // should read that request's outcome without requiring another Send or refresh.
  await context.setOffline(true);
  await expect.poll(() => page.evaluate(() => navigator.onLine)).toBe(false);
  edge.setState('accepted');
  edge.setMode('normal');
  await context.setOffline(false);
  await expect(page.locator('[data-sf-live-status="accepted"]')).toBeVisible({ timeout: 6_000 });
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status="accepted"]')).toBeVisible();
  await page.locator('[data-sf-status-action="order-again"]').click();
  await page.locator('[data-sf-dock-cta="cart"]').click();
  const survivingLines = page.locator('[data-sf-cart-line]');
  await expect(survivingLines).toHaveCount(1);
  await expect(survivingLines).toContainText([secondNote]);
  await expect(survivingLines).not.toContainText(ITEM_NOTES[0]);
  expect(edge.actions[0].action).toBe('submit');
  expect(edge.actions.slice(1).every(action => action.action === 'status' && action.requestId === edge.actions[0].requestId && action.slug === slug)).toBe(true);
  expect(edge.writes).toBe(1);
  expect(edge.ledger.size).toBe(1);
  expect(edge.remote).toEqual([]);
  expect(edge.pageErrors).toEqual([]);
});

test('network loss at commit keeps tracking on the loaded document until the browser reconnects', async ({ page, context }) => {
  const slug = 'sf-browser-disconnected-at-commit';
  const edge = await offlineEdge(context, page, 'disconnect-on-commit');
  await page.setViewportSize({ width: 390, height: 844 });
  await prepare(page, 'ar', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect.poll(() => page.evaluate(() => navigator.onLine)).toBe(false);
  await expect(page.locator('[data-sf-live-status="unknown"]')).toBeVisible();
  await expect(page).toHaveURL(BASE + routeFor('ar', slug, 'review'));
  await expect(page.locator('[data-sf-cta="send"]')).toHaveCount(0);
  expect(edge.writes).toBe(1);
  expect(edge.ledger.size).toBe(1);

  edge.setState('accepted');
  edge.setMode('normal');
  await context.setOffline(false);
  await expect(page).toHaveURL(BASE + routeFor('ar', slug, 'track'));
  await expect(page.locator('[data-sf-live-status="accepted"]')).toBeVisible();
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status="accepted"]')).toBeVisible();
  expect(edge.writes).toBe(1);
  expect(edge.ledger.size).toBe(1);
  expect(edge.actions.filter(action => action.action === 'status').length).toBeGreaterThan(0);
  expect(edge.actions.every(action => action.slug === slug && action.requestId === edge.actions[0].requestId)).toBe(true);
  expect(edge.remote).toEqual([]);
  expect(edge.pageErrors).toEqual([]);
});

test.describe('menu entry on a slow connection', () => {
  test.use({ hasTouch: true, viewport: { width: 390, height: 844 } });

  test('the first tap opens the chosen item after scripts arrive', async ({ page, context }) => {
    const edge = await offlineEdge(context, page);
    let resume!: () => void;
    const gate = new Promise<void>(resolve => { resume = resolve; });
    await page.route('**/_next/static/**/*.js', async route => { await gate; await route.fallback(); });
    const itemDocuments: string[] = [];
    page.on('request', request => {
      if (request.isNavigationRequest() && new URL(request.url()).searchParams.has('item')) itemDocuments.push(request.url());
    });
    await page.goto(routeFor('en', 'sf-browser-slow-menu', 'menu'), { waitUntil: 'commit' });
    const action = page.getByRole('button', { name: /^(Customise item|View item):/ }).first();
    try {
      await expect(action).toBeVisible();
      const id = await action.getAttribute('data-sf-item');
      expect(id).toBeTruthy();
      await Promise.all([
        page.waitForURL(url => url.searchParams.get('item') === id, { waitUntil: 'commit' }),
        action.tap({ noWaitAfter: true }),
      ]);
    } finally { resume(); }
    const sheet = page.locator('[data-sf-sheet="product"]');
    await expect(sheet).toBeVisible();
    await sheet.getByRole('button', { name: storefrontMessages('en').close, exact: true }).click();
    await expect(sheet).toHaveCount(0);
    await action.tap();
    await expect(sheet).toBeVisible();
    await page.goBack();
    await expect(sheet).toHaveCount(0);
    expect(itemDocuments).toHaveLength(1);
    expect(edge.writes).toBe(0);
  });
});

test('price consent shows offsetting changes on mobile and waits for explicit approval', async ({ page, context }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const edge = await offlineEdge(context, page, 'price-change');
  await page.goto(routeFor('ar', 'sf-browser-price-consent', 'menu'));
  await addLine(page, ITEM_NOTES[0], 2, 2);
  await page.locator('[data-sf-dock-cta="cart"]').click();
  await page.locator('[data-sf-cta="cart-checkout"]').click();
  await page.locator('[data-sf-field="fullName"]').fill(NAME);
  await page.locator('[data-sf-field="phone"]').fill(LOCAL_PHONE);
  await page.locator('[data-sf-cta="to-review"]').click();
  const send = page.locator('[data-sf-cta="send"]');
  await send.click();
  const panel = page.locator('[data-sf-price-change]');
  await expect(panel).toBeVisible();
  await expect(panel.getByRole('heading')).toBeFocused();
  await expect(panel.getByRole('row').filter({ hasText: orderMessages('ar').extraPrice })).toContainText('₪6');
  await expect(panel.getByRole('row').filter({ hasText: orderMessages('ar').extraPrice })).toContainText('₪5');
  await expect(panel.getByRole('button', { name: orderMessages('ar').editCart })).toBeVisible();
  await expect(send).toContainText(orderMessages('ar').confirmPrice);
  await assertPage(page, 'ar');
  await picture(page, 'ar-390-price-consent.png');
  expect(edge.ledger.size).toBe(0); expect(edge.writes).toBe(1);
  await send.click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  expect(edge.ledger.size).toBe(1); expect(edge.writes).toBe(2);
  expect(edge.submissions[1].reviewed_quote!.lines[0].base_minor).toBe(edge.submissions[0].reviewed_quote!.lines[0].base_minor + 200);
  expect(edge.submissions[1].reviewed_quote!.grand_total_minor).toBe(edge.submissions[0].reviewed_quote!.grand_total_minor);
  expect(edge.remote).toEqual([]); expect(edge.pageErrors).toEqual([]);
});

test('older rejected response without public reason remains usable and recovers without a new submission', async ({ page, context }) => {
  const edge = await offlineEdge(context, page); const slug = 'sf-browser-private-reason';
  await prepare(page, 'ar', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  edge.setState('rejected');
  await page.locator('[data-sf-status-action="refresh"]').click();
  await expect(page.locator('[data-sf-live-status="rejected"]')).toBeVisible();
  await expect(page.locator('[data-sf-customer-rejection-reason]')).toHaveCount(0);
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status="rejected"]')).toBeVisible();
  await expect(page.locator('[data-sf-customer-rejection-reason]')).toHaveCount(0);
  expect(edge.writes).toBe(1); expect(edge.ledger.size).toBe(1);
  expect(edge.remote).toEqual([]); expect(edge.pageErrors).toEqual([]);
});

test('lost response after commit reconciles before reload and never repeats the saved request', async ({ page, context }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const edge = await offlineEdge(context, page, 'lost-commit'); const slug = 'sf-browser-lost-commit';
  await prepare(page, 'en', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  expect(edge.actions.slice(0, 2).map((action) => action.action)).toEqual(['submit', 'status']);
  expect(edge.writes).toBe(1); expect(edge.ledger.size).toBe(1); assertPayload(edge.submissions[0], false);
  edge.setState('accepted'); await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status="accepted"]')).toBeVisible();
  await expect(page).toHaveURL(`${BASE}${routeFor('en', slug, 'track')}`);
  expect(edge.writes).toBe(1); expect(edge.actions.filter((action) => action.action === 'status').length).toBeLessThan(10);
  expect(edge.pageErrors).toEqual([]);
});
test('not-found reconciliation permits only an explicit exact original retry; reload permits status only', async ({ page, context }) => {
  const edge = await offlineEdge(context, page, 'missing'); const slug = 'sf-browser-missing-retry';
  await prepare(page, 'en', slug, false); await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-status-action="retry-original"]')).toBeVisible(); expect(edge.writes).toBe(1);
  await assertPublicContact(page, 'en');
  await page.locator('[data-sf-status-action="retry-original"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible(); expect(edge.writes).toBe(2); expect(edge.ledger.size).toBe(1);
  expect(JSON.stringify(edge.submissions[0]) === JSON.stringify(edge.submissions[1]), 'retry must retain the exact private body').toBe(true);
  await page.reload({ waitUntil: 'networkidle' }); await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  expect(edge.writes).toBe(2); await expect(page.locator('[data-sf-status-action="retry-original"]')).toHaveCount(0);
});

test('unknown and recovered unavailable status retain public contact without a repeated write', async ({ page, context }) => {
  const edge = await offlineEdge(context, page, 'unavailable'); const slug = 'sf-browser-contact-recovery';
  await prepare(page, 'en', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="unknown"]')).toBeVisible();
  await assertPublicContact(page, 'en');
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status="unknown"]')).toBeVisible();
  await assertPublicContact(page, 'en');
  expect(edge.writes).toBe(1); expect(edge.ledger.size).toBe(0);
  edge.setMode('normal');
  await page.locator('[data-sf-status-action="refresh"]').click();
  await expect(page.locator('[data-sf-live-status="not_found"]')).toBeVisible();
  await assertPublicContact(page, 'en');
  await expect(page.locator('[data-sf-status-action="retry-original"]')).toHaveCount(0);
  expect(edge.writes).toBe(1); expect(edge.remote).toEqual([]); expect(edge.pageErrors).toEqual([]);
});
test('tenant and capability separation prevents cross-tenant or substituted-token status reads', async ({ page, context }) => {
  const edge = await offlineEdge(context, page); const slug = 'sf-browser-owner-a';
  await prepare(page, 'en', slug, false); await page.locator('[data-sf-cta="send"]').click(); await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  const forged = await page.evaluate(async ({ edgeURL, owner }) => {
    const saved = JSON.parse(sessionStorage.getItem(`bizbot:web-order:${owner}`)!);
    const wrongToken = saved.status_token[0] === 'A' ? `B${saved.status_token.slice(1)}` : `A${saved.status_token.slice(1)}`;
    const results = [];
    for (const [slug, status_token] of [[owner, wrongToken], ['sf-browser-owner-b', saved.status_token]]) {
      const response = await fetch(edgeURL, { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, credentials: 'omit', cache: 'no-store', redirect: 'error', referrerPolicy: 'no-referrer', body: JSON.stringify({ action: 'status', slug, request_id: saved.request_id, status_token }) });
      results.push({ status: response.status, error: (await response.json()).error });
    }
    return results;
  }, { edgeURL: EDGE, owner: slug });
  expect(forged).toEqual([{ status: 404, error: 'not_found' }, { status: 404, error: 'not_found' }]);
  const reads = edge.actions.length;
  await page.goto(routeFor('en', 'sf-browser-owner-b', 'menu'), { waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-track-order]')).toHaveCount(0);
  await page.goto(routeFor('en', 'sf-browser-owner-b', 'track'), { waitUntil: 'networkidle' });
  expect(edge.actions.length).toBe(reads);
  await expect(page.locator('[data-sf-live-status="pending"]')).toHaveCount(0);
  await page.goto(routeFor('en', 'sf-browser-owner-b', 'review'), { waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-live-status]')).toHaveCount(0); expect(edge.actions.length).toBe(reads);
  expect(edge.writes).toBe(1); await expect(page.locator('[data-sf-cta="send"]')).toHaveCount(0);
});
test('backend ordering flag OFF stays browse-only with identical production admission source', async ({ page, context }) => {
  const edge = await offlineEdge(context, page);
  await page.goto(routeFor('en', 'sf-browser-profile-off', 'menu'), { waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-notice="ordering-off"]')).toBeVisible();
  await page.goto(routeFor('en', 'sf-browser-profile-off', 'review'), { waitUntil: 'networkidle' });
  await expect(page).toHaveURL(`${BASE}${routeFor('en', 'sf-browser-profile-off', 'cart')}`);
  await expect(page.locator('[data-sf-cta="send"]')).toHaveCount(0); expect(edge.writes).toBe(0);
});
test('blocked session storage fails closed before any write and CSP blocks unapproved remote connections', async ({ page, context }) => {
  await context.addInitScript(() => {
    const set = Storage.prototype.setItem;
    Storage.prototype.setItem = function (key, value) { if (key.startsWith('bizbot:web-order:')) throw new DOMException('blocked synthetic storage', 'SecurityError'); set.call(this, key, value); };
  });
  const edge = await offlineEdge(context, page); const slug = 'sf-browser-blocked-storage';
  await prepare(page, 'en', slug, false); await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-banner="order-failure"]')).toBeVisible(); expect(edge.writes).toBe(0);
  const blocked = await page.evaluate(async () => {
    const violations: string[] = [];
    document.addEventListener('securitypolicyviolation', (event) => violations.push(event.effectiveDirective));
    let failed = false;
    try { await fetch('https://unapproved.invalid/synthetic-verification', { credentials: 'omit' }); } catch { failed = true; }
    await new Promise((resolve) => setTimeout(resolve, 50));
    return { failed, violations };
  });
  expect(blocked.failed).toBe(true); expect(blocked.violations).toContain('connect-src'); expect(edge.remote).toEqual([]);
});

test('live cart resumes across document reloads and language links in its original tab', async ({ page, context }) => {
  const slug = 'sf-browser-tab-draft';
  const edge = await offlineEdge(context, page);
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(routeFor('ar', slug, 'menu'), { waitUntil: 'networkidle' });
  await addLine(page, ITEM_NOTES[0], 2, 2);
  await addLine(page, ITEM_NOTES[1]);
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-dock-cta="cart"]')).toBeVisible();
  const menu = page.locator('details:has(a[hreflang="he"])').first();
  await menu.locator('summary').click();
  await menu.locator('a[hreflang="he"]').click();
  await expect(page).toHaveURL(new RegExp('/he/s/' + slug + '/menu'));
  await page.locator('[data-sf-dock-cta="cart"]').click();
  const cartLines = page.locator('[data-sf-cart-line]');
  await expect(cartLines).toHaveCount(2);
  await expect(cartLines.nth(0)).toContainText(ITEM_NOTES[0]);
  await expect(cartLines.nth(0)).toContainText('2×');
  await expect(cartLines.nth(1)).toContainText(ITEM_NOTES[1]);
  await expect(page.locator('[data-sf-cart-draft="restored"]')).toBeVisible();
  await picture(page, 'he-restored-cart.png');
  await page.reload({ waitUntil: 'networkidle' });
  await expect(cartLines).toHaveCount(2);
  const anotherTab = await context.newPage();
  await anotherTab.goto(routeFor('he', slug, 'cart'), { waitUntil: 'networkidle' });
  await expect(anotherTab.locator('[data-sf-empty="cart"]')).toBeVisible();
  await anotherTab.close();
  await page.goto(routeFor('ar', 'sf-browser-another-cafe', 'cart'), { waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-empty="cart"]')).toBeVisible();
  await page.goto(routeFor('en', slug, 'cart'), { waitUntil: 'networkidle' });
  await expect(cartLines).toHaveCount(2);
  await page.locator('[data-sf-cta="cart-checkout"]').click();
  await expect(page.locator('[data-sf-field="fullName"]')).toBeVisible();
  await page.locator('[data-sf-field="fullName"]').fill(NAME);
  await page.locator('[data-sf-field="phone"]').fill(PHONE);
  await page.locator('[data-sf-field="orderNotes"]').fill(ORDER_NOTE);
  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-field="fullName"]')).toHaveValue('');
  await expect(page.locator('[data-sf-field="phone"]')).toHaveValue('');
  await expect(page.locator('[data-sf-field="orderNotes"]')).toHaveValue('');
  // Once the server acknowledges this order, a return to the menu cannot resurrect it.
  await page.locator('[data-sf-field="fullName"]').fill(NAME);
  await page.locator('[data-sf-field="phone"]').fill(PHONE);
  await page.locator('[data-sf-cta="to-review"]').click();
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  await assertPrivateStorage(page, slug);
  expect(edge.writes).toBe(1);
  await page.goto(routeFor('en', slug, 'menu'), { waitUntil: 'networkidle' });
  await expect(page.locator('[data-sf-dock-cta="cart"]')).toHaveCount(0);
  expect(edge.writes).toBe(1);
  expect(edge.pageErrors).toEqual([]);
});

test('pickup readiness replaces the countdown on the phone and survives navigation without a second submission', async ({ page, context }) => {
  const slug = 'sf-browser-pickup-elapsed';
  const edge = await offlineEdge(context, page);
  await page.setViewportSize({width:390, height:844});
  await prepare(page, 'en', slug, false);
  await page.locator('[data-sf-cta="send"]').click();
  await expect(page.locator('[data-sf-live-status="pending"]')).toBeVisible();
  edge.acceptWithEta(edge.submissions[0], 20, Date.now());
  await page.goto(routeFor('en',slug,'menu'));
  const dock=page.locator('[data-sf-active-order-dock]');
  await expect(dock.locator('[data-sf-order-remaining]')).toBeVisible();
  edge.setPickupPhase('ready');
  await expect(dock).toContainText('Ready for pickup',{timeout:17000});
  await expect(dock.locator('[data-sf-order-remaining]')).toHaveCount(0);
  await dock.click();
  await expect(page.locator('[data-sf-pickup-phase="ready"]')).toContainText('Ready for pickup');
  await expect(page.locator('[data-sf-acceptance-eta]')).toHaveCount(0);
  edge.setPickupPhase('picked_up');
  await page.locator('[data-sf-status-action="refresh"]').click();
  await expect(page.locator('[data-sf-pickup-phase="picked_up"]')).toContainText('Order collected');
  await page.goto(routeFor('en',slug,'menu'));
  await expect(page.locator('[data-sf-track-order]')).toBeVisible();
  await expect(dock).toHaveCount(0);
  expect(edge.writes).toBe(1);
  expect(edge.remote).toEqual([]);
});
