// Local pickup simulation. Discard contact details; retain a short-lived anonymous receipt.
import { createHash } from 'node:crypto';
import { isDeepStrictEqual } from 'node:util';
import '../../tests/support/ts-resolver.mjs';
import { menus } from './catalog.mjs';

const { normalizeWebOrder, validateIdentity } = await import('../../src/orders/validation.ts');
const { reviewedQuote } = await import('../../src/orders/priceConsent.ts');

const receipts = new Map();
const hash = value => createHash('sha256').update(value).digest('hex');
const error = (status, code) => [status, { ok: false, error: code }];
const ttl = 30 * 60 * 1000;
const acceptanceDelayMs = 4_000;

function quoteFor(order, menu) {
  const lines = order.items.map(line => {
    const item = menu.items.find(row => row.id === line.menu_item_id);
    if (!item) throw new Error('invalid item');
    const groups = menu.modifiers.filter(row => row.item_id === item.id);
    const chosen = new Map();
    const option_minor = line.modifiers.map(mod => {
      const option = menu.modifier_options.find(row => row.id === mod.modifier_option_id);
      const group = groups.find(row => row.id === option?.modifier_id);
      if (!group || mod.quantity !== 1) throw new Error('invalid option');
      chosen.set(group.id, (chosen.get(group.id) ?? 0) + 1);
      return option.price_delta_minor;
    });
    for (const group of groups) {
      const count = chosen.get(group.id) ?? 0;
      if (count < group.min_select || (group.max_select !== null && count > group.max_select)) throw new Error('invalid selection');
    }
    const base_minor = item.base_price_minor;
    const line_total_minor = (base_minor + option_minor.reduce((sum, delta) => sum + delta, 0)) * line.quantity;
    return { base_minor, option_minor, line_total_minor };
  });
  const subtotal_minor = lines.reduce((sum, row) => sum + row.line_total_minor, 0);
  // Both local shops publish tax disabled.
  return { profile_version: menu.menu_version.split('.')[0], lines, subtotal_minor, tax_total_minor: 0, grand_total_minor: subtotal_minor };
}

export function handleOrder(body, now = Date.now()) {
  try {
    const { action, slug, request_id, status_token } = body;
    validateIdentity({ slug, request_id, status_token });
    const menu = menus.get(slug);
    if (!menu || !['submit', 'status'].includes(action)) return error(404, 'not_found');
    for (const [key, record] of receipts) if (record.until <= now) receipts.delete(key);
    const key = slug + ':' + request_id;
    let record = receipts.get(key);
    const proof = hash(status_token);
    if (record && record.proof !== proof) return error(404, 'not_found');
    const replayed = !!record;
    if (action === 'submit') {
      const order = normalizeWebOrder(body.order);
      const quote = quoteFor(order, menu);
      if (!isDeepStrictEqual(reviewedQuote(body.reviewed_quote, order), quote)) return [409, { ok: false, error: 'price_changed', request_id, quote }];
      const fingerprint = hash(JSON.stringify(order));
      if (record && record.fingerprint !== fingerprint) return error(409, 'idempotency_conflict');
      if (!record) {
        if (receipts.size >= 500) return error(429, 'capacity_reached');
        const { subtotal_minor, tax_total_minor, grand_total_minor } = quote;
        const delay = slug === 'maps-preview' ? 25_000 : acceptanceDelayMs;
        record = { proof, fingerprint, decisionAt: now + delay, until: now + ttl, totals: { currency_code: 'ILS', subtotal_minor, tax_total_minor, grand_total_minor } };
        receipts.set(key, record);
        if (slug === 'maps-lost-reply') {
          return [503, { ok: false, request_id, error: 'submission_outcome_unknown', uncertain: true }];
        }
      }
    }
    if (!record) return error(404, 'not_found');
    if (slug === 'maps-lost-reply' && action === 'status' && now < record.decisionAt) {
      return [503, { ok: false, error: 'status_unavailable', uncertain: false }];
    }
    let status = 'pending';
    if (now >= record.decisionAt) status = slug === 'maps-rejected' ? 'rejected' : 'accepted';
    return [200, {
      ok: true, request_id, status, expires_at: new Date(record.until).toISOString(), replayed, totals: record.totals,
      ...(status === 'accepted' && action === 'status' ? { acceptance_eta: {
        preparation_minutes: 15, accepted_at: new Date(record.decisionAt).toISOString(),
        ready_at: new Date(record.decisionAt + 15 * 60_000).toISOString(), timezone: 'Asia/Jerusalem',
      } } : {}),
      ...(status === 'rejected' ? { customer_rejection_reason: 'نفدت الوجبة المختارة لهذا الطلب التجريبي.' } : {}),
    }];
  } catch { return error(400, 'invalid_request'); }
}
