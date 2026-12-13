/** Tab-scoped cart records and submitted line IDs, independent of catalog validation. */
import type { CartState } from '@/source/types';
import { RECOVERY_MAX_AGE_MS } from '@/orders/contract';
import { isValidSlug } from '@/theme/sanitize';

export const MENU_VERSION = /^([0-9]+)\.[0-9]+$/;
const MAX_DRAFT_LENGTH = 1024 * 1024;
function draftKey(slug: string): string {
  return 'sf:v1:tab-cart:' + slug;
}

// Link only local line IDs to the private request. A reload between the write
// and its acknowledgement must never clear items added for the next order.
function submittedKey(slug: string) { return 'sf:v1:submitted-lines:' + slug; }

function readSubmittedLines(slug: string): { requestId: string; lineIds: string[] } | null {
  try {
    const text = window.sessionStorage.getItem(submittedKey(slug));
    if (!text || text.length > 4096) return null;
    const marker: unknown = JSON.parse(text);
    const now = Date.now();
    if (!record(marker) || typeof marker.requestId !== 'string' || !Array.isArray(marker.lineIds)
        || !marker.lineIds.every(id => typeof id === 'string') || typeof marker.expiresAt !== 'number'
        || !Number.isSafeInteger(marker.expiresAt) || marker.expiresAt <= now || marker.expiresAt > now + RECOVERY_MAX_AGE_MS) {
      window.sessionStorage.removeItem(submittedKey(slug));
      return null;
    }
    return { requestId: marker.requestId, lineIds: marker.lineIds };
  } catch { return null; }
}

export function isSubmittedLine(slug: string, id: string): boolean {
  return readSubmittedLines(slug)?.lineIds.includes(id) ?? false;
}

export function markSubmittedLines(slug: string, requestId: string, lineIds: readonly string[]): boolean {
  try {
    const marker = JSON.stringify({ requestId, lineIds, expiresAt: Date.now() + RECOVERY_MAX_AGE_MS });
    window.sessionStorage.setItem(submittedKey(slug), marker);
    return window.sessionStorage.getItem(submittedKey(slug)) === marker;
  } catch { return false; }
}

/** A definitive validation failure releases the marker, leaving its draft editable. */
export function settleSubmittedLines(slug: string, requestId: string, retire: boolean): readonly string[] {
  try {
    const key = submittedKey(slug);
    const marker = readSubmittedLines(slug);
    if (!marker || marker.requestId !== requestId) return [];
    if (retire) {
      const saved = readRecord(slug);
      if (record(saved) && Array.isArray(saved.lines)) {
        const ids = new Set(marker.lineIds);
        const lines = saved.lines.filter(line => !record(line) || typeof line.lineId !== 'string' || !ids.has(line.lineId));
        if (!lines.length) forgetLiveCartDraft(slug);
        else if (lines.length !== saved.lines.length) window.sessionStorage.setItem(draftKey(slug), JSON.stringify({ ...saved, lines }));
      }
    }
    window.sessionStorage.removeItem(key);
    return retire ? marker.lineIds : [];
  } catch { return []; }
}

export function forgetLiveCartDraft(slug: string): void {
  if (!isValidSlug(slug)) return;
  try { window.sessionStorage.removeItem(draftKey(slug)); } catch { /* Storage can be refused. */ }
}

/** Only selections, kitchen notes and the last accepted public menu display. */
export function writeLiveCartDraft(cart: CartState, expiresAt: number): void {
  if (!isValidSlug(cart.slug)) return;
  if (!cart.lines.length || !MENU_VERSION.test(cart.menuVersion)) {
    forgetLiveCartDraft(cart.slug);
    return;
  }
  try {
    const lines = cart.lines.map(({ lineId, itemId, qty, selections, note, seen }) => ({
      lineId, itemId, qty, selections, note,
      seen: seen && { profile: seen.profile, name: seen.name, unit: seen.unit, components: seen.components, optionLabels: seen.optionLabels },
    }));
    const text = JSON.stringify({ schema: 1, slug: cart.slug, menuVersion: cart.menuVersion, expiresAt, lines });
    if (text.length <= MAX_DRAFT_LENGTH) {
      window.sessionStorage.setItem(draftKey(cart.slug), text);
      return;
    }
  } catch { /* Keep the active cart in memory. */ }
  // A failed replacement must never restore an older version of the draft.
  forgetLiveCartDraft(cart.slug);
}

export function readRecord(slug: string): unknown {
  try {
    const text = window.sessionStorage.getItem(draftKey(slug));
    if (!text) return null;
    if (text.length <= MAX_DRAFT_LENGTH) return JSON.parse(text);
  } catch { /* Ignore malformed or unavailable storage. */ }
  forgetLiveCartDraft(slug);
  return null;
}

export function record(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}
