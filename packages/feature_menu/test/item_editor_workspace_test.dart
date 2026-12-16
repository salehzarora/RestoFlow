import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_core/restoflow_core.dart' show Failure;
import 'package:restoflow_feature_menu/src/screens/item_editor_screen.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

const _item = MenuItem(
  id: 'product',
  organizationId: demoOrganizationId,
  restaurantId: demoRestaurantId,
  branchId: demoBranchId,
  menuCategoryId: 'food',
  name: 'Panini',
  description: 'Sourdough',
  basePriceMinor: 4050,
  currencyCode: demoCurrencyCode,
  defaultStationId: 'station',
  imagePath: 'private-original',
  sku: 'unique',
  displayOrder: 0,
  itemType: 'food',
  tags: ['popular'],
  attributes: {
    'prep_components': [
      {
        'name': 'bread',
        'quantity': 1,
        'unit': 'pcs',
        'classifier_option_id': 'big',
        'classifier_option_name': 'Large',
      },
    ],
  },
  isActive: true,
);

Modifier _group(
  String id, {
  bool single = false,
  int min = 0,
  int? limit = 2,
}) => Modifier(
  id: id,
  organizationId: demoOrganizationId,
  restaurantId: demoRestaurantId,
  branchId: demoBranchId,
  menuItemId: _item.id,
  name: id,
  selectionType: single ? 'single' : 'multiple',
  minSelect: min,
  maxSelect: 1,
  isRequired: false,
  displayOrder: single ? 0 : 1,
  isActive: true,
  allowQuantity: !single,
  maxQuantity: single ? null : limit,
);

ModifierOption _option(String id, String group, String name, int delta) =>
    ModifierOption(
      id: id,
      organizationId: demoOrganizationId,
      restaurantId: demoRestaurantId,
      branchId: demoBranchId,
      modifierId: group,
      name: name,
      priceDeltaMinor: delta,
      displayOrder: 0,
      isActive: true,
    );

class _Store extends InMemoryMenuStore {
  _Store({int min = 0})
    : super(
        categories: const [
          MenuCategory(
            id: 'food',
            organizationId: demoOrganizationId,
            restaurantId: demoRestaurantId,
            branchId: demoBranchId,
            name: 'Food',
            displayOrder: 0,
            isActive: true,
          ),
        ],
        items: const [_item],
        modifiers: [
          _group('Size', single: true),
          _group('Extras', min: min),
        ],
        modifierOptions: [
          _option('big', 'Size', 'Large', 1000),
          _option('small', 'Size', 'Small', 0),
          _option('legacy', 'Size', 'Legacy discount', -15),
          _option('cheese', 'Extras', 'Cheese', 125),
          _option('herbs', 'Extras', 'Herbs', 50),
        ],
      );

  Completer<void>? hold;
  int? failAfter;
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
    if (failAfter == 0) {
      failAfter = null;
      return const Failure(MenuServerFailure());
    }
    if (failAfter != null) failAfter = failAfter! - 1;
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

  @override
  Future<MenuSnapshot> load(MenuScope scope) async {
    await hold?.future;
    return super.load(scope);
  }
}

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = _key(key);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<GlobalKey<ItemEditorViewState>> _open(
  WidgetTester tester,
  _Store store, {
  bool newItem = false,
  bool duplicate = false,
  String language = 'en',
  double width = 1300,
  VoidCallback? onClose,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 860);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final key = GlobalKey<ItemEditorViewState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: menuFeatureOverrides(
        scope: demoMenuScope,
        readSource: store,
        writer: store,
      ),
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              final snapshot = ref.watch(menuSnapshotProvider).valueOrNull;
              if (snapshot == null) return const SizedBox();
              return ItemEditorView(
                key: key,
                scope: demoMenuScope,
                snapshot: snapshot,
                target: MenuEditorTarget(
                  item: newItem || duplicate ? null : _item,
                  categoryId: 'food',
                ),
                duplicateSource: duplicate ? _item : null,
                onClose: onClose ?? () {},
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return key;
}

void main() {
  testWidgets(
    'preview changes unit cost using distinct limits and repeat caps without a write',
    (tester) async {
      final store = _Store();
      final key = await _open(tester, store);
      String amount() => tester.widget<Text>(_key('menu-preview-total')).data!;
      expect(amount(), '40.50 ILS');
      await _tap(tester, 'menu-preview-choice-big');
      await _tap(tester, 'menu-preview-choice-cheese');
      await _tap(tester, 'menu-preview-plus-cheese');
      expect(amount(), '53.00 ILS');
      expect(
        tester.widget<IconButton>(_key('menu-preview-plus-cheese')).onPressed,
        isNull,
      );
      expect(
        tester.widget<InkWell>(_key('menu-preview-choice-herbs')).onTap,
        isNull,
      );
      expect(_key('menu-preview-choice-legacy'), findsNothing);
      expect(
        (await store.load(
          demoMenuScope,
        )).modifierOptions.singleWhere((o) => o.id == 'legacy').priceDeltaMinor,
        -15,
      );
      await _tap(tester, 'menu-preview-choice-small');
      expect(amount(), '43.00 ILS');
      expect(key.currentState!.hasPendingChanges, isFalse);
      await tester.enterText(_key('menu-item-price'), '42.30');
      await tester.pumpAndSettle();
      expect(amount(), '44.80 ILS');
      expect(
        (await store.load(demoMenuScope)).items.single.basePriceMinor,
        4050,
      );
    },
  );

  testWidgets(
    'leave guard protects details and blocks navigation while saving',
    (tester) async {
      final store = _Store();
      var closed = false;
      final key = await _open(tester, store, onClose: () => closed = true);
      await tester.enterText(_key('menu-item-name'), 'Edited');
      expect(key.currentState!.hasPendingChanges, isTrue);
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      await _tap(tester, 'menu-item-stay');
      expect(closed, isFalse);
      store.hold = Completer<void>();
      await tester.tap(_key('menu-item-save'));
      await tester.pump();
      expect(await key.currentState!.requestLeave(), isFalse);
      store.hold!.complete();
      await tester.pumpAndSettle();
      expect(key.currentState!.hasPendingChanges, isFalse);
      expect((await store.load(demoMenuScope)).items.single.name, 'Edited');
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
    },
  );

  testWidgets(
    'inactive draft stays open for photos and options, later save reuses its ID',
    (tester) async {
      final store = _Store();
      var closed = false;
      await _open(tester, store, newItem: true, onClose: () => closed = true);
      await tester.enterText(_key('menu-item-name'), 'Baguette');
      await tester.enterText(_key('menu-item-price'), '12.30');
      await _tap(tester, 'menu-item-save-options');
      await _tap(tester, 'menu-item-save-inactive');
      expect(closed, isFalse);
      expect(_key('menu-jump-images'), findsOneWidget);
      expect(_key('menu-jump-extras'), findsOneWidget);
      final saved = (await store.load(demoMenuScope)).items.last;
      expect(saved.isActive, isFalse);
      await _tap(tester, 'menu-jump-general');
      await tester.enterText(_key('menu-item-name'), 'Revised');
      await _tap(tester, 'menu-item-save');
      final snapshot = await store.load(demoMenuScope);
      expect(snapshot.items, hasLength(2));
      expect(snapshot.items.last.id, saved.id);
      expect(snapshot.items.last.name, 'Revised');
    },
  );

  testWidgets(
    'copy starts local, then saves inactive without reusing media, SKU or source IDs',
    (tester) async {
      final store = _Store();
      final key = await _open(tester, store, duplicate: true);
      expect(key.currentState!.hasPendingChanges, isTrue);
      expect((await store.load(demoMenuScope)).items, hasLength(1));
      await _tap(tester, 'menu-item-continue');
      final snapshot = await store.load(demoMenuScope);
      expect(snapshot.items, hasLength(2));
      final copy = snapshot.items.last;
      expect(copy.isActive, isFalse);
      expect(copy.imagePath, isNull);
      expect(copy.sku, isNull);
      expect(copy.defaultStationId, isNull);
      expect(copy.description, 'Sourdough');
      expect(copy.tags, contains('popular'));
      final groups = snapshot.modifiersForItem(copy.id);
      expect(groups, hasLength(2));
      final big = snapshot
          .optionsForModifier(groups.first.id)
          .singleWhere((o) => o.name == 'Large');
      expect(big.id, isNot('big'));
      expect(copy.prepComponents.single.classifierOptionId, big.id);
      expect(snapshot.items.first.imagePath, 'private-original');
      expect(key.currentState!.hasPendingChanges, isFalse);
    },
  );

  testWidgets(
    'impossible distinct choice requirement is visible and blocks activation',
    (tester) async {
      final store = _Store(min: 2);
      await _open(tester, store);
      expect(find.textContaining('Minimum 2, available 1'), findsWidgets);
      await tester.enterText(_key('menu-item-name'), 'Changed');
      await _tap(tester, 'menu-item-save');
      expect((await store.load(demoMenuScope)).items.single.name, 'Panini');
    },
  );

  testWidgets(
    'a saved inactive draft stays offline until interrupted copy is resumed',
    (tester) async {
      final store = _Store();
      await _open(tester, store, newItem: true);
      await tester.enterText(_key('menu-item-name'), 'Baguette');
      await tester.enterText(_key('menu-item-price'), '12.30');
      await _tap(tester, 'menu-item-save-options');
      await _tap(tester, 'menu-item-save-inactive');
      final saved = (await store.load(demoMenuScope)).items.last;
      expect(saved.isActive, isFalse);
      await _tap(tester, 'menu-copy-choose-source');
      await _tap(tester, 'menu-copy-source-product');
      await _tap(tester, 'menu-copy-preview-apply');
      await _tap(tester, 'menu-copy-replace-accept');
      await _tap(tester, 'menu-jump-general');
      final active = find.byType(SwitchListTile).first;
      await tester.ensureVisible(active);
      await tester.tap(active);
      await tester.pumpAndSettle();
      store.failAfter = 1;
      await _tap(tester, 'menu-item-save');
      final partial = await store.load(demoMenuScope);
      expect(partial.modifiersForItem(saved.id), hasLength(2));
      expect(partial.modifierOptions, hasLength(6));
      expect(
        partial.items.singleWhere((i) => i.id == saved.id).isActive,
        isFalse,
      );
      await _tap(tester, 'menu-item-save');
      final complete = await store.load(demoMenuScope);
      expect(complete.items, hasLength(2));
      expect(
        complete.items.singleWhere((i) => i.id == saved.id).isActive,
        isTrue,
      );
      expect(complete.modifiersForItem(saved.id), hasLength(2));
      expect(complete.modifierOptions, hasLength(10));
      expect(
        complete.items.singleWhere((i) => i.id == _item.id).basePriceMinor,
        _item.basePriceMinor,
      );
    },
  );

  testWidgets(
    'interrupted duplicate remains inactive and locks saved rows until resumed',
    (tester) async {
      final store = _Store()..failAfter = 1;
      final original = (await store.load(demoMenuScope)).modifierOptions;
      final key = await _open(tester, store, duplicate: true);
      final active = find.byType(SwitchListTile).first;
      await tester.ensureVisible(active);
      await tester.tap(active);
      await tester.pumpAndSettle();
      await _tap(tester, 'menu-item-continue');
      final partial = await store.load(demoMenuScope);
      final id = partial.items.last.id;
      expect(partial.items.last.isActive, isFalse);
      expect(key.currentState!.hasPendingChanges, isTrue);
      expect(
        tester.widget<TextButton>(_key('menu-copy-discard')).onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(_key('menu-copy-draft-group-edit-Size'))
            .onPressed,
        isNull,
      );
      await _tap(tester, 'menu-item-save');
      final complete = await store.load(demoMenuScope);
      expect(complete.items, hasLength(2));
      expect(complete.items.last.id, id);
      expect(complete.items.last.isActive, isTrue);
      expect(complete.modifiersForItem(id), hasLength(2));
      final copiedIds = complete.modifiersForItem(id).map((m) => m.id).toSet();
      final copied = complete.modifierOptions.where(
        (o) => copiedIds.contains(o.modifierId),
      );
      expect(complete.modifierOptions, hasLength(original.length * 2));
      expect(
        copied.map((o) => (o.name, o.priceDeltaMinor)),
        unorderedEquals(original.map((o) => (o.name, o.priceDeltaMinor))),
      );
      expect(
        copied
            .map((o) => o.id)
            .toSet()
            .intersection(original.map((o) => o.id).toSet()),
        isEmpty,
      );
      expect(key.currentState!.hasPendingChanges, isFalse);
    },
  );

  testWidgets('pasting an oversized price never throws or saves', (
    tester,
  ) async {
    final store = _Store();
    await _open(tester, store);
    await tester.enterText(
      _key('menu-item-price'),
      '999999999999999999999999999999999999',
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'menu-item-save');
    expect((await store.load(demoMenuScope)).items.single.basePriceMinor, 4050);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['ar', 'he', 'en']) {
    testWidgets(
      'compact $language editor retains edits through section and preview changes',
      (tester) async {
        final store = _Store();
        final key = await _open(tester, store, language: language, width: 320);
        await tester.enterText(_key('menu-item-name'), 'Updated');
        await _tap(tester, 'menu-jump-extras');
        await _tap(tester, 'menu-item-preview-toggle');
        expect(_key('menu-preview-total'), findsOneWidget);
        await _tap(tester, 'menu-preview-choice-big');
        await _tap(tester, 'menu-item-preview-toggle');
        await _tap(tester, 'menu-item-preview-toggle');
        expect(
          tester.widget<Text>(_key('menu-preview-total')).data,
          '50.50 ILS',
        );
        await _tap(tester, 'menu-item-preview-toggle');
        await _tap(tester, 'menu-jump-general');
        expect(
          tester.widget<TextField>(_key('menu-item-name')).controller!.text,
          'Updated',
        );
        expect(key.currentState!.hasPendingChanges, isTrue);
        await tester.tap(find.byType(BackButtonIcon));
        await tester.pumpAndSettle();
        await _tap(tester, 'menu-item-leave');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
