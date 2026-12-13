import { MAX_QTY, MIN_QTY } from '@/money/pricing';
import { MAX_DISTINCT_MODIFIERS } from '@/orders/modifierLimit';
import { validOrderNotes } from '@/orders/notes';
import type { CartDisplay, CartLine, CartState, MenuItem, ModifierGroup } from '@/source/types';
import { isValidSlug } from '@/theme/sanitize';
import { emptyCart, MAX_LINES } from './cartStorage';
import { readRecord, record, forgetLiveCartDraft, writeLiveCartDraft, MENU_VERSION } from './liveCartStorage';

export { writeLiveCartDraft, isSubmittedLine, settleSubmittedLines, markSubmittedLines, forgetLiveCartDraft } from './liveCartStorage';

export const LIVE_CART_TTL = 2 * 60 * 60 * 1000;
export type DraftNotice = 'restored' | 'adjusted' | null;
export interface LiveCartDraft {
  readonly cart: CartState;
  readonly expiresAt: number;
  readonly notice: DraftNotice;
}

function safeId(value: unknown): value is string {
  return typeof value === 'string' && /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/.test(value);
}

function amount(value: unknown): value is number {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0 && value <= 10_000_000;
}

function label(value: unknown): value is string {
  return typeof value === 'string' && value.length <= 512 && !/[\p{Cc}\p{Cs}\u202a-\u202e\u2066-\u2069]/u.test(value);
}

function display(raw: unknown, profile: string): CartDisplay {
  if (!record(raw) || typeof raw.profile !== 'string' || !/^\d{1,19}$/.test(raw.profile)) return { profile };
  const { name, unit, components, optionLabels } = raw;
  if (!label(name) || !Array.isArray(optionLabels) || optionLabels.length > MAX_DISTINCT_MODIFIERS || !optionLabels.every(label)
    || !amount(unit) || !Array.isArray(components) || !components.length ||
    components.length > MAX_DISTINCT_MODIFIERS + 1 || !components.every(amount)) return { profile: raw.profile };
  return { profile: raw.profile, name, unit, components, optionLabels };
}

// Validate the record independent of today's menu. An unavailable meal or a
// removed option is still a valid draft, but can no longer be quoted or sent.
function restoreLine(raw: unknown, profile: string): CartLine | null {
  if (!record(raw)) return null;
  const { lineId, itemId, qty, note, selections } = raw;
  if (!safeId(lineId) || !safeId(itemId)
    || typeof qty !== 'number' || !Number.isInteger(qty) || qty < MIN_QTY || qty > MAX_QTY
    || !validOrderNotes(note, 140) || /[\x7f-\x9f]/u.test(note) || !record(selections)) return null;
  const choices: Record<string, readonly string[]> = Object.create(null);
  let distinct = 0;
  for (const [id, selected] of Object.entries(selections)) {
    if (!safeId(id) || !Array.isArray(selected) || selected.length > MAX_DISTINCT_MODIFIERS * MAX_QTY
      || !selected.every(safeId)) return null;
    const unique = new Set(selected);
    distinct += unique.size;
    if (distinct > MAX_DISTINCT_MODIFIERS || [...unique].some(v => selected.filter(s => s === v).length > MAX_QTY)) return null;
    if (selected.length) choices[id] = selected;
  }
  return { lineId, itemId, qty, selections: choices, note, seen: display(raw.seen, profile) };
}

/** A profile revision can be a new banner or a new branch. Preserve the
 * original profile on each line until the visitor confirms the current one. */
export function restoreLiveCart(
  slug: string, menuVersion: string, items: readonly MenuItem[], groups: readonly ModifierGroup[],
  held: LiveCartDraft | null, now = Date.now(),
): LiveCartDraft {
  const empty = { cart: emptyCart(slug, menuVersion), expiresAt: now + LIVE_CART_TTL, notice: null };
  if (!isValidSlug(slug)) return empty;
  const raw = held ? { ...held.cart, expiresAt: held.expiresAt } : readRecord(slug);
  if (!raw) return empty;
  if (!record(raw) || raw.schema !== 1 || raw.slug !== slug || typeof raw.menuVersion !== 'string'
    || !Array.isArray(raw.lines) || raw.lines.length > MAX_LINES || typeof raw.expiresAt !== 'number'
    || !Number.isSafeInteger(raw.expiresAt) || raw.expiresAt <= now || raw.expiresAt > now + LIVE_CART_TTL) {
    forgetLiveCartDraft(slug);
    return empty;
  }
  const profile = MENU_VERSION.exec(raw.menuVersion)?.[1];
  if (!profile || !MENU_VERSION.test(menuVersion)) {
    forgetLiveCartDraft(slug);
    return empty;
  }
  const lines: CartLine[] = [];
  const seen = new Set<string>();
  for (const rawLine of raw.lines) {
    const line = restoreLine(rawLine, profile);
    if (!line || seen.has(line.lineId)) continue;
    seen.add(line.lineId);
    lines.push(line);
  }
  const cart = { ...empty.cart, lines };
  const changed = lines.length !== raw.lines.length || raw.menuVersion !== menuVersion;
  // Do not overwrite the saved draft just because a cached route was visited.
  if (lines.length !== raw.lines.length) writeLiveCartDraft(cart, raw.expiresAt);
  const notice = changed ? 'adjusted' : held ? held.notice : lines.length ? 'restored' : null;
  return { cart, expiresAt: raw.expiresAt, notice };
}
