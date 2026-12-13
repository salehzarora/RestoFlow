import { modifierSelectionValid, unitPriceMinor } from '@/money/pricing';
import { groupsFor } from '@/source/lookup';
import type { CartLine, CartState, MenuItem, ModifierGroup } from '@/source/types';

export interface CartIssue {
  readonly kind: 'price' | 'unavailable' | 'options' | 'profile' | 'review';
  readonly name?: string;
  readonly line?: CartLine;
  readonly previous?: number;
  readonly current?: number;
  readonly editable?: boolean;
}

// Keep the accepted display separate from the menu used to quote. A stale ISR
// document, a reload or an unrelated edit must never become implicit consent.
function displayFor(line: CartLine, item: MenuItem, groups: readonly ModifierGroup[], version: string) {
  const selected = groupsFor(item.groupIds, groups);
  const options = selected.flatMap(g => g.options.filter(o => line.selections[g.id]?.includes(o.id))
    .map(o => ({ ...o, label: g.removal ? '✕ ' + o.name : o.name })));
  options.sort((a, b) => a.id < b.id ? -1 : a.id === b.id ? 0 : 1);
  return {
    profile: version.split('.')[0], name: item.name,
    unit: unitPriceMinor(item, selected, line.selections),
    components: [item.priceMinor, ...options.map(o => o.priceDeltaMinor)],
    optionLabels: options.map(o => o.label),
  };
}

export function reviewCart(cart: CartState, items: readonly MenuItem[], groups: readonly ModifierGroup[]) {
  const issues: CartIssue[] = [];
  const lines: CartLine[] = [];
  const profile = cart.menuVersion.split('.')[0];
  let changedProfile = false;
  let unverified = false;
  for (const line of cart.lines) {
    const item = items.find(i => i.id === line.itemId);
    const seen = line.seen;
    // Older storefronts did not save a display price. Never invent an old one.
    if (seen && seen.profile !== profile) changedProfile = true;
    if (!item || item.soldOut) {
      issues.push({ kind: 'unavailable', line, name: item?.name ?? seen?.name });
      continue;
    }
    if (Object.keys(line.selections).some(id => !item.groupIds.includes(id)) ||
        item.groupIds.some(id => {
          const group = groups.find(g => g.id === id);
          return !group || !modifierSelectionValid(group, line.selections[id] ?? []);
        })) {
      issues.push({ kind: 'options', line, name: item.name, editable: true });
      continue;
    }
    lines.push(line);
    const current = displayFor(line, item, groups, cart.menuVersion);
    if (seen?.optionLabels && (seen.optionLabels.length !== current.optionLabels.length ||
        seen.optionLabels.some((label, i) => label !== current.optionLabels[i]))) {
      issues.push({ kind: 'review', name: item.name, line });
    }
    if (seen?.unit === undefined || !seen.components || !seen.optionLabels) unverified = true;
    else if (seen.unit !== current.unit) {
      issues.push({ kind: 'price', name: item.name, line, previous: seen.unit, current: current.unit });
    } else if (seen.name !== current.name || seen.components.length !== current.components.length ||
      seen.components.some((amount, i) => amount !== current.components[i])) unverified = true;
  }
  if (unverified) issues.unshift({ kind: 'review' });
  if (changedProfile) issues.unshift({ kind: 'profile' });
  return { issues, pricedState: lines.length === cart.lines.length ? cart : { ...cart, lines } };
}

/** Record only what was shown on add, explicit sheet save or review. */
export function acknowledge(cart: CartState, items: readonly MenuItem[], groups: readonly ModifierGroup[], lineId?: string): CartState {
  const profile = cart.menuVersion.split('.')[0];
  const { pricedState } = reviewCart(cart, items, groups);
  return { ...cart, lines: cart.lines.map(line => {
    if (lineId && line.lineId !== lineId) return line;
    if (!pricedState.lines.includes(line)) return line;
    const item = items.find(i => i.id === line.itemId);
    if (!item) return line;
    const seen = displayFor(line, item, groups, cart.menuVersion);
    // An edit is not confirmation that a different branch should receive the order.
    return { ...line, seen: { ...seen, profile: lineId ? line.seen?.profile ?? profile : profile } };
  }) };
}
