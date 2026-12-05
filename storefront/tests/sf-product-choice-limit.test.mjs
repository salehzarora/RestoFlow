import './support/ts-resolver.mjs';
import assert from 'node:assert/strict';
import { test } from 'node:test';
const { currentSelections, distinctCount, blockedByLineLimit } = await import('../src/ui/storefront/product/selection.ts');

const single = { id: 'size', single: true, options: [{id: 'a'}, {id: 'b'}] };
const extras = { id: 'extras', single: false, options: Array.from({length: 21}, (_, i) => ({id: 'e' + i})) };

test('editing uses current menu options, counts repeated extras once and respects the shared line limit', () => {
  const ids = extras.options.slice(0, 19).map(o => o.id);
  const selected = currentSelections([single, extras], {size: ['a'], extras: [...ids, 'e3', 'stale'], removed: ['old']});
  assert.deepEqual(selected.extras, [...ids, 'e3']);
  assert.ok(!('removed' in selected));
  const count = distinctCount(selected);
  assert.equal(count, 20);
  assert.equal(blockedByLineLimit(count, extras, selected.extras, 'e19'), true);
  assert.equal(blockedByLineLimit(count, extras, selected.extras, 'e3'), false);
  assert.equal(blockedByLineLimit(count, single, selected.size, 'b'), false);
  assert.equal(blockedByLineLimit(count, single, [], 'a'), true);
  assert.equal(blockedByLineLimit(count - 1, extras, selected.extras, 'e19'), false);
});
