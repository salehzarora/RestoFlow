import type { ReviewedQuote, WebOrder } from './contract';
import { exactObject, invalid } from './validation';

function amount(value: unknown): number {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0 || value > 10_000_000) invalid();
  return value;
}

export function reviewedQuote(value: unknown, order: WebOrder): ReviewedQuote {
  const q = exactObject(value, ['profile_version', 'lines', 'subtotal_minor', 'tax_total_minor', 'grand_total_minor', ...(order.delivery ? ['delivery_fee_minor'] : [])]);
  const fee = order.delivery ? amount(q.delivery_fee_minor) : 0;
  if (typeof q.profile_version !== 'string' || !/^[0-9]{1,19}$/.test(q.profile_version)) invalid();
  if (!Array.isArray(q.lines) || q.lines.length !== order.items.length) invalid();
  const lines = q.lines.map((entry, index) => {
    const item = order.items[index];
    const line = exactObject(entry, ['base_minor', 'option_minor', 'line_total_minor']);
    const base_minor = amount(line.base_minor);
    const line_total_minor = amount(line.line_total_minor);
    if (!Array.isArray(line.option_minor) || line.option_minor.length !== item.modifiers.length) invalid();
    const option_minor = Object.freeze(line.option_minor.map(amount));
    const unit = item.modifiers.reduce((sum, modifier, i) => sum + option_minor[i] * modifier.quantity, base_minor);
    if (unit * item.quantity !== line_total_minor) invalid();
    return Object.freeze({ base_minor, option_minor, line_total_minor });
  });
  const subtotal_minor = amount(q.subtotal_minor);
  const tax_total_minor = amount(q.tax_total_minor);
  if (order.delivery && tax_total_minor !== 0) invalid();
  const grand_total_minor = amount(q.grand_total_minor);
  if (lines.reduce((sum, line) => sum + line.line_total_minor, 0) !== subtotal_minor
    || subtotal_minor + fee + tax_total_minor !== grand_total_minor) invalid();
  return Object.freeze({ ...(order.delivery ? { delivery_fee_minor: fee } : {}), profile_version: q.profile_version, lines: Object.freeze(lines), subtotal_minor, tax_total_minor, grand_total_minor });
}
