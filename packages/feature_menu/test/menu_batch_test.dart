import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_core/restoflow_core.dart' show Failure;
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_feature_menu/src/data/menu_batch.dart';
import 'package:restoflow_feature_menu/src/data/menu_catalog.dart';

const _category = MenuCategory(
  id: 'drinks',
  organizationId: demoOrganizationId,
  restaurantId: demoRestaurantId,
  branchId: demoBranchId,
  name: 'Drinks',
  displayOrder: 0,
  isActive: true,
);

MenuItem _item(
  String id, {
  String org = demoOrganizationId,
  String restaurant = demoRestaurantId,
  String? branch = demoBranchId,
  String currency = 'ILS',
  int price = 1001,
}) => MenuItem(
  id: id,
  organizationId: org,
  restaurantId: restaurant,
  branchId: branch,
  menuCategoryId: 'drinks',
  name: 'Drink $id',
  description: 'With ice',
  basePriceMinor: price,
  currencyCode: currency,
  defaultStationId: 'cold',
  displayOrder: 7,
  isActive: true,
  imagePath: 'image-$id',
  itemType: 'drink',
  tags: const ['new'],
  prepMinutes: 3,
  sku: 'sku-$id',
  kitchenNote: 'Shake',
  attributes: const {
    'custom': {'unit': 'cup'},
    kMenuAttrPrepComponents: [
      {'name': 'Ice', 'quantity': 2},
    ],
  },
);

Modifier _group(
  String item, {
  String? id,
  String name = 'إضافة',
  int min = 1,
}) => Modifier(
  id: id ?? 'g-$item',
  organizationId: demoOrganizationId,
  restaurantId: demoRestaurantId,
  branchId: demoBranchId,
  menuItemId: item,
  name: name,
  selectionType: 'multiple',
  isRequired: true,
  minSelect: min,
  maxSelect: null,
  allowQuantity: true,
  maxQuantity: 3,
  displayOrder: 1,
  isActive: true,
);

List<ModifierOption> _options(
  String group, {
  int delta = 125,
  String? target,
}) => [
  for (final i in [0, 1])
    ModifierOption(
      id: '$group-$i',
      organizationId: demoOrganizationId,
      restaurantId: demoRestaurantId,
      branchId: demoBranchId,
      modifierId: group,
      displayOrder: i + 3,
      isActive: true,
      name: i == 0 ? 'Oat' : 'Soy',
      priceDeltaMinor: i == 0 ? delta : 0,
      kitchenMeat: i == 0
          ? {
              'quantity': 2,
              'unit': 'cup',
              'classifier_option_id': target ?? '$group-1',
              'classifier_option_name': 'Soy',
            }
          : null,
    ),
];

class _Store extends InMemoryMenuStore {
  _Store({List<Modifier>? groups, List<ModifierOption>? options, this.failAt})
    : super(
        categories: const [_category],
        items: [
          for (final id in ['a', 'b', 'c', 'd']) _item(id),
        ],
        modifiers: groups ?? [_group('a')],
        modifierOptions: options ?? _options('g-a'),
      );

  final int? failAt;
  int writes = 0;

  @override
  Future<MenuWriteOutcome> upsertModifierOption({
    required MenuScope scope,
    String? id,
    required String modifierId,
    required String name,
    int priceDeltaMinor = 0,
    int? displayOrder,
    bool isActive = true,
    Map<String, dynamic>? kitchenMeat,
  }) async {
    writes++;
    if (writes == failAt) return const Failure(MenuTransientFailure());
    return super.upsertModifierOption(
      scope: scope,
      id: id,
      modifierId: modifierId,
      name: name,
      priceDeltaMinor: priceDeltaMinor,
      displayOrder: displayOrder,
      isActive: isActive,
      kitchenMeat: kitchenMeat,
    );
  }

  Future<MenuCatalog> read() async =>
      MenuCatalog(await load(demoMenuScope), demoMenuScope);

  Future<MenuBatchResult> apply(
    MenuCatalog before,
    MenuBatchPlan plan,
    List<String> selected, {
    bool Function()? active,
    void Function(int)? progress,
  }) async {
    final container = ProviderContainer(
      overrides: menuFeatureOverrides(
        scope: demoMenuScope,
        readSource: this,
        writer: this,
      ),
    );
    addTearDown(container.dispose);
    return plan.apply(
      before,
      [for (final id in selected) before.items[id]!],
      container.read(menuRepositoryProvider),
      container.read(menuWriteControllerProvider),
      active: active ?? () => true,
      progress: progress ?? (_) {},
    );
  }
}

void main() {
  test(
    'change one copy of a rule without rewriting choices or changing a sibling',
    () async {
      final store = _Store(
        groups: [_group('a'), _group('b')],
        options: [..._options('g-a'), ..._options('g-b')],
      );
      final before = await store.read();
      final source = before.additions['a']!.single;
      final plan = MenuBatchPlan(
        MenuBatchAction.editRules,
        source: source,
        rules: (
          selectionType: 'multiple',
          minSelect: 1,
          maxSelect: 2,
          isRequired: true,
          allowQuantity: true,
          maxQuantity: 4,
        ),
      );
      final applied = await store.apply(before, plan, ['b']);
      expect(applied.complete, isTrue);
      final after = await store.read();
      expect(after.additions['a']!.single.revision, source.revision);
      expect(after.additions['b']!.single.group.maxQuantity, 4);
      expect(
        after.additions['b']!.single.options.map((o) => o.id),
        before.additions['b']!.single.options.map((o) => o.id),
      );
    },
  );
  test('percent rounds the final price once, including ties on reductions', () {
    int? next(int price, int points) => MenuBatchPlan(
      MenuBatchAction.percent,
      amount: points,
    ).price(_item('a', price: price));
    expect(next(101, 5000), 152);
    expect(next(101, -5000), 51);
    expect(next(10000, 125), 10125);
    expect(next(1001, -10000), 0);
    expect(next(1001, -10001), isNull);
    expect(next(2147483647, 100), isNull);
    expect(
      const MenuBatchPlan(
        MenuBatchAction.amount,
        amount: -1002,
      ).price(_item('a')),
      isNull,
    );
  });

  test(
    'catalog scope excludes foreign rows and plans distinguish branch availability from price ownership',
    () {
      final other = _item('x', branch: 'other');
      final c = MenuCatalog(
        MenuSnapshot(
          categories: const [_category],
          items: [
            _item('a'),
            _item('shared', branch: null),
            _item('currency', currency: 'USD'),
            _item('org', org: 'other'),
            _item('restaurant', restaurant: 'other'),
            other,
          ],
          modifiers: [_group('a'), _group('x')],
          modifierOptions: [..._options('g-a'), ..._options('g-x')],
        ),
        demoMenuScope,
      );
      expect(c.items.keys, unorderedEquals(['a', 'shared', 'currency']));
      expect(c.library.values.single.single.item.id, 'a');
      expect(c.results('اضافه oat').single.id, 'a');
      const price = MenuBatchPlan(MenuBatchAction.amount, amount: 10);
      expect(price.allowed(c, c.items['a']!), isTrue);
      expect(price.allowed(c, _item('a', restaurant: 'other')), isFalse);
      expect(price.allowed(c, c.items['currency']!), isFalse);
      expect(price.allowed(c, c.items['shared']!), isFalse);
      expect(
        const MenuBatchPlan(
          MenuBatchAction.soldOut,
        ).allowed(c, c.items['shared']!),
        isTrue,
      );
    },
  );

  test(
    'stale review, duplicate selection and lost scope block every write',
    () async {
      final store = _Store();
      final before = await store.read();
      const plan = MenuBatchPlan(MenuBatchAction.percent, amount: 5000);
      expect((await store.apply(before, plan, ['a', 'a'])).complete, isFalse);
      expect(
        (await store.apply(before, plan, ['a'], active: () => false)).count,
        0,
      );
      // A second operator changes only B's price after the first preview.
      const concurrent = MenuBatchPlan(MenuBatchAction.amount, amount: 799);
      expect((await store.apply(before, concurrent, ['b'])).complete, isTrue);
      final result = await store.apply(before, plan, ['a', 'b']);
      expect(result.complete, isFalse);
      expect(result.count, 0);
      final after = await store.read();
      expect(after.items['a']!.basePriceMinor, 1001);
      expect(after.items['b']!.basePriceMinor, 1800);
    },
  );

  test(
    'selected price edit retains kitchen, media, ordering and custom fields',
    () async {
      final store = _Store();
      final before = await store.read();
      final progress = <int>[];
      final result = await store.apply(
        before,
        const MenuBatchPlan(MenuBatchAction.percent, amount: 5000),
        ['a'],
        progress: progress.add,
      );
      expect(result.complete, isTrue);
      expect(progress, [1]);
      final after = await store.read();
      final item = after.items['a']!;
      expect(item.basePriceMinor, 1502);
      expect(item.defaultStationId, 'cold');
      expect(item.prepMinutes, 3);
      expect(item.kitchenNote, 'Shake');
      expect(item.description, 'With ice');
      expect(item.sku, 'sku-a');
      expect(item.itemType, 'drink');
      expect(item.imagePath, 'image-a');
      expect(item.tags, ['new']);
      expect(item.displayOrder, 7);
      expect(item.attributes, before.items['a']!.attributes);
      expect(after.items['b']!.basePriceMinor, 1001);
    },
  );

  test(
    'copy remaps local links, then rejects another copy and equivalent Arabic names',
    () async {
      final store = _Store(
        groups: [
          _group('a'),
          _group('c', name: ' اضافـه '),
        ],
      );
      final before = await store.read();
      final source = before.additions['a']!.single;
      final copy = MenuBatchPlan(MenuBatchAction.copy, source: source);
      expect(copy.allowed(before, before.items['c']!), isFalse);
      expect((await store.apply(before, copy, ['b'])).complete, isTrue);
      final after = await store.read();
      final installed = after.additions['b']!.single;
      expect(installed.group.isActive, isTrue);
      expect(installed.signature, source.signature);
      expect(installed.revision, isNot(source.revision));
      expect(
        installed.options.first.kitchenMeatClassifierOptionId,
        installed.options.last.id,
      );
      expect(installed.options.last.id, isNot(source.options.last.id));
      expect((await store.apply(after, copy, ['b'])).complete, isFalse);
      expect((await store.read()).additions['b']!.length, 1);
    },
  );

  test(
    'partial copy stays inactive, reports no success and stops before next item',
    () async {
      final store = _Store(failAt: 2);
      final before = await store.read();
      final copy = MenuBatchPlan(
        MenuBatchAction.copy,
        source: before.additions['a']!.single,
      );
      final result = await store.apply(before, copy, ['b', 'c']);
      expect(result.complete, isFalse);
      expect(result.count, 0);
      expect(store.writes, 2);
      final after = await store.read();
      expect(after.additions['b']!.single.group.isActive, isFalse);
      expect(
        after
            .additions['b']!
            .single
            .options
            .single
            .kitchenMeatClassifierOptionId,
        isEmpty,
      );
      expect(after.additions['c'], isEmpty);
      expect(copy.allowed(after, after.items['b']!), isFalse);
    },
  );

  test(
    'an edit changes only selected exact matches and preserves sibling options',
    () async {
      final store = _Store(
        groups: [
          for (final id in ['a', 'b', 'c', 'd']) _group(id),
        ],
        options: [
          ..._options('g-a'),
          ..._options('g-b'),
          ..._options('g-c'),
          ..._options('g-d', delta: 126),
        ],
      );
      final before = await store.read();
      final source = before.additions['a']!.single;
      final edit = MenuBatchPlan(
        MenuBatchAction.editOption,
        source: source,
        optionName: 'Coconut',
        amount: 225,
      );
      expect(edit.allowed(before, before.items['d']!), isFalse);
      expect(
        MenuBatchPlan(
          MenuBatchAction.editOption,
          source: source,
          optionName: ' SOY ',
        ).allowed(before, before.items['b']!),
        isFalse,
      );
      expect((await store.apply(before, edit, ['b', 'd'])).count, 0);
      expect(store.writes, 0);
      expect((await store.apply(before, edit, ['b'])).complete, isTrue);
      expect(store.writes, 1);
      final after = await store.read();
      for (final id in ['a', 'c', 'd']) {
        expect(
          after.additions[id]!.single.revision,
          before.additions[id]!.single.revision,
        );
      }
      final updated = after.additions['b']!.single.options;
      expect(updated.first.name, 'Coconut');
      expect(updated.first.priceDeltaMinor, 225);
      expect(
        updated.first.kitchenMeat,
        before.additions['b']!.single.options.first.kitchenMeat,
      );
      expect(updated.last.name, 'Soy');
      expect(updated.last.priceDeltaMinor, 0);
    },
  );

  test(
    'ambiguous matches and options changed after review are not edited',
    () async {
      final store = _Store(
        groups: [
          _group('a'),
          _group('b'),
          _group('b', id: 'other'),
          _group('c'),
        ],
        options: [
          ..._options('g-a'),
          ..._options('g-b'),
          ..._options('other'),
          ..._options('g-c'),
        ],
      );
      final before = await store.read();
      final edit = MenuBatchPlan(
        MenuBatchAction.editOption,
        source: before.additions['a']!.single,
        optionName: 'Coconut',
        amount: 200,
      );
      expect(edit.allowed(before, before.items['b']!), isFalse);
      expect(edit.allowed(before, before.items['c']!), isTrue);
      await store.upsertModifierOption(
        scope: demoMenuScope,
        id: 'g-c-1',
        modifierId: 'g-c',
        name: 'Soy',
        priceDeltaMinor: 50,
      );
      final result = await store.apply(before, edit, ['c']);
      expect(result.complete, isFalse);
      expect(store.writes, 1);
      final choices = (await store.read()).additions['c']!.single.options;
      expect(choices.first.name, 'Oat');
      expect(choices.last.priceDeltaMinor, 50);
    },
  );

  test(
    'negative choices and external classifier links prevent template copy',
    () async {
      final store = _Store(
        groups: [_group('a', min: 2), _group('b')],
        options: [
          ..._options('g-a', delta: -50),
          ..._options('g-b', target: 'g-a-1'),
        ],
      );
      final c = await store.read();
      expect(
        c.findings['a'],
        containsAll([MenuFinding.negative, MenuFinding.insufficient]),
      );
      for (final id in ['a', 'b']) {
        expect(c.additions[id]!.single.portable, isFalse);
        expect(
          MenuBatchPlan(
            MenuBatchAction.copy,
            source: c.additions[id]!.single,
          ).allowed(c, c.items['c']!),
          isFalse,
        );
      }
    },
  );
}
