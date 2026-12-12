import assert from 'node:assert/strict';
import test from 'node:test';
import { MENU_ITEMS } from '../src/source/menu-fixture.ts';
import { MODIFIER_GROUPS } from '../src/source/modifier-fixture.ts';
import { packFlowCatalog, unpackFlowCatalog } from '../src/ui/storefront/checkout/flowCatalog.ts';

test('catalog round-trip preserves menu photos, prices, modifier rules and extra published fields', () => {
  const preview = { url: '/test-photo.webp', width: 240, height: 320 };
  const items = [
    ...MENU_ITEMS,
    { ...MENU_ITEMS[0], id: 'custom', image: null, imageVariants: [preview], detailImage: preview,
      imageFit: 'whole-image', carouselCrop: true, cardLayout: 'cutout', soldOut: true },
  ];
  const groups = [
    ...MODIFIER_GROUPS,
    { ...MODIFIER_GROUPS[0], id: 'extra', required: false, single: false, min: 1,
      allowQuantity: true, maxQuantity: 3, max: 2, removal: true,
      options: [{ ...MODIFIER_GROUPS[0].options[0], publishedLabel: 'Special' }] },
  ];
  for (const catalog of [{ items, groups }, { items: [], groups: [] }]) {
    const payload = JSON.stringify(packFlowCatalog(catalog.items, catalog.groups));
    assert.deepEqual(unpackFlowCatalog(JSON.parse(payload)), catalog);
  }
});
