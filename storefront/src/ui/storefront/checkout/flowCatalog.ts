import type { MenuItem, ModifierGroup, ModifierOption } from '@/source/types';

// Menu, search and checkout share one catalog per document. Common fields have a
// fixed wire order. Only rows with extra published fields need a trailing object.
function trailingFields<T extends object>(fields: T): [] | [T] {
  return Object.keys(fields).length === 0 ? [] : [fields];
}

function packItem(item: MenuItem) {
  const { id, categoryId, name, description, priceMinor, image, groupIds,
    featured, signature, badge, soldOut, hasOptions, ...appearance } = item;
  return [id, categoryId, name, description, priceMinor, image, groupIds,
    featured, signature, badge, soldOut, hasOptions, ...trailingFields(appearance)] as const;
}

function packOption({ id, name, priceDeltaMinor, ...other }: ModifierOption) {
  return [id, name, priceDeltaMinor, ...trailingFields(other)] as const;
}

function packGroup({ id, name, required, single, options, ...rules }: ModifierGroup) {
  return [id, name, required, single, options.map(packOption), ...trailingFields(rules)] as const;
}

export function packFlowCatalog(items: readonly MenuItem[], groups: readonly ModifierGroup[]) {
  return { items: items.map(packItem), groups: groups.map(packGroup) };
}

export function unpackFlowCatalog(catalog: ReturnType<typeof packFlowCatalog>): {
  items: MenuItem[];
  groups: ModifierGroup[];
} {
  const items = catalog.items.map(([id, categoryId, name, description, priceMinor, image, groupIds,
    featured, signature, badge, soldOut, hasOptions, appearance]) => ({
    ...appearance, id, categoryId, name, description, priceMinor, image, groupIds,
    featured, signature, badge, soldOut, hasOptions,
  }));
  const groups = catalog.groups.map(([id, name, required, single, choices, rules]) => ({
    ...rules, id, name, required, single,
    options: choices.map(([id, name, priceDeltaMinor, other]) => ({ ...other, id, name, priceDeltaMinor })),
  }));
  return { items, groups };
}
