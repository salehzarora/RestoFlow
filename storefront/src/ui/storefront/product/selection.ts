import type { ModifierGroup, ModifierSelections } from '@/source/types';
import { MAX_DISTINCT_MODIFIERS } from '@/orders/modifierLimit';

/** A previously configured line may still name options that left the menu. */
export function currentSelections(groups: readonly ModifierGroup[], saved: ModifierSelections): ModifierSelections {
  const current: Record<string, readonly string[]> = {};
  for (const group of groups) {
    const chosen = saved[group.id];
    if (!chosen?.length) continue;
    const options = new Set(group.options.map(option => option.id));
    const remaining = chosen.filter(id => options.has(id));
    if (remaining.length) current[group.id] = remaining;
  }
  return current;
}

export function distinctCount(selections: ModifierSelections): number {
  return Object.values(selections).reduce((count, ids) => count + new Set(ids).size, 0);
}

/** Removal and replacing a single choice do not add another distinct option. */
export function blockedByLineLimit(count: number, group: ModifierGroup, chosen: readonly string[], option: string): boolean {
  return count >= MAX_DISTINCT_MODIFIERS && !chosen.includes(option) && !(group.single && chosen.length > 0);
}
