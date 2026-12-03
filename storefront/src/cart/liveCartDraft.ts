import { MAX_QTY, MIN_QTY, modifierSelectionValid } from '@/money/pricing';
import { MAX_DISTINCT_MODIFIERS } from '@/orders/modifierLimit';
import { validOrderNotes } from '@/orders/notes';
import type { CartLine, CartState, MenuItem, ModifierGroup } from '@/source/types';
import { isValidSlug } from '@/theme/sanitize';
import { emptyCart, MAX_LINES } from './cartStorage';

export const LIVE_CART_TTL = 2 * 60 * 60 * 1000;
const MAX_DRAFT_LENGTH = 1024 * 1024;
const VERSION = /^([0-9]+)\.[0-9]+$/;
export type DraftNotice = 'restored' | 'adjusted' | null;
export interface LiveCartDraft {
  readonly cart: CartState;
  readonly expiresAt: number;
  readonly notice: DraftNotice;
}

function draftKey(slug: string): string {
  return 'sf:v1:tab-cart:' + slug;
}

export function forgetLiveCartDraft(slug: string): void {
  if (!isValidSlug(slug)) return;
  try { window.sessionStorage.removeItem(draftKey(slug)); } catch { /* Storage can be refused. */ }
}

/** Only IDs, quantities and per-item kitchen notes belong in this tab's cart. */
export function writeLiveCartDraft(cart: CartState, expiresAt: number): void {
  if (!isValidSlug(cart.slug)) return;
  if (!cart.lines.length || !VERSION.test(cart.menuVersion)) {
    forgetLiveCartDraft(cart.slug);
    return;
  }
  try {
    const lines = cart.lines.map(({ lineId, itemId, qty, selections, note }) => ({ lineId, itemId, qty, selections, note }));
    const text = JSON.stringify({ schema: 1, slug: cart.slug, menuVersion: cart.menuVersion, expiresAt, lines });
    if (text.length <= MAX_DRAFT_LENGTH) {
      window.sessionStorage.setItem(draftKey(cart.slug), text);
      return;
    }
  } catch { /* Keep the active cart in memory. */ }
  // A failed replacement must never restore an older version of the draft.
  forgetLiveCartDraft(cart.slug);
}

function readRecord(slug: string): unknown {
  try {
    const text = window.sessionStorage.getItem(draftKey(slug));
    if (!text) return null;
    if (text.length <= MAX_DRAFT_LENGTH) return JSON.parse(text);
  } catch { /* Ignore malformed or unavailable storage. */ }
  forgetLiveCartDraft(slug);
  return null;
}

function record(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function restoreLine(raw: unknown, items: readonly MenuItem[], groups: readonly ModifierGroup[]): CartLine | null {
  if (!record(raw)) return null;
  const { lineId, itemId, qty, note, selections } = raw;
  if (typeof lineId !== 'string' || !/^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/.test(lineId)
    || typeof qty !== 'number' || !Number.isInteger(qty) || qty < MIN_QTY || qty > MAX_QTY
    || !validOrderNotes(note, 140) || /[\x7f-\x9f]/u.test(note) || !record(selections)) return null;
  const item = items.find(entry => entry.id === itemId);
  if (!item || item.soldOut || Object.keys(selections).some(id => !item.groupIds.includes(id))) return null;
  const choices: Record<string, readonly string[]> = Object.create(null);
  let distinct = 0;
  for (const id of item.groupIds) {
    const group = groups.find(entry => entry.id === id);
    const selected = Object.hasOwn(selections, id) ? selections[id] : [];
    if (!group || !Array.isArray(selected) || selected.length > MAX_DISTINCT_MODIFIERS * MAX_QTY
      || !selected.every(option => typeof option === 'string') || !modifierSelectionValid(group, selected)) return null;
    distinct += new Set(selected).size;
    if (distinct > MAX_DISTINCT_MODIFIERS) return null;
    if (selected.length) choices[id] = selected;
  }
  return { lineId, itemId: item.id, qty, selections: choices, note };
}

/**
 * The public menu version starts with the profile revision. Reassigning the
 * serving branch increments it, including when both branches serve identical
 * restaurant-wide items. A catalog-only revision is safe to reconcile by ID.
 */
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
  const profile = VERSION.exec(menuVersion)?.[1];
  if (!profile || VERSION.exec(raw.menuVersion)?.[1] !== profile) {
    forgetLiveCartDraft(slug);
    return empty;
  }
  const lines: CartLine[] = [];
  const seen = new Set<string>();
  for (const rawLine of raw.lines) {
    const line = restoreLine(rawLine, items, groups);
    if (!line || seen.has(line.lineId)) continue;
    seen.add(line.lineId);
    lines.push(line);
  }
  const cart = { ...empty.cart, lines };
  const changed = lines.length !== raw.lines.length || raw.menuVersion !== menuVersion;
  if (changed) writeLiveCartDraft(cart, raw.expiresAt);
  const notice = changed ? 'adjusted' : held ? held.notice : lines.length ? 'restored' : null;
  return { cart, expiresAt: raw.expiresAt, notice };
}
