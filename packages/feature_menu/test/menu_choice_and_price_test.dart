import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_feature_menu/testing.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

const _item = 'item-cappuccino';
const _group = 'mod-cap-extras';

/// Mount the real menu read below the navigator, as in the dashboard.
Future<AppLocalizations> _open(
  WidgetTester tester,
  InMemoryMenuStore store,
  Future<bool> Function(BuildContext) open, {
  String locale = 'en',
  MenuScope scope = demoMenuScope,
}) async {
  late AppLocalizations l10n;
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: ProviderScope(
        overrides: menuFeatureOverrides(
          scope: scope,
          readSource: store,
          writer: store,
        ),
        child: Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              l10n = AppLocalizations.of(context);
              final ready = ref.watch(menuSnapshotProvider).hasValue;
              return FilledButton(
                onPressed: ready ? () => open(context) : null,
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return l10n;
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key)).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester, AppLocalizations l10n) async {
  await tester.tap(find.text(l10n.menuSaveAction));
  await tester.pumpAndSettle();
}

void main() {
  for (final optional in [false, true]) {
    testWidgets(
      'new group is inactive and maps single choice (optional=$optional)',
      (tester) async {
        final store = buildDemoMenuStore();
        final l = await _open(
          tester,
          store,
          (context) => showModifierFormDialog(
            context,
            menuItemId: _item,
            initialName: 'Milk',
          ),
          locale: optional ? 'ar' : 'he',
        );
        if (optional) {
          await _tap(tester, 'menu-modifier-selection');
          await _tap(tester, 'menu-modifier-choice-optional');
        }
        expect(find.byKey(const Key('menu-modifier-min')), findsNothing);
        expect(find.byKey(const Key('menu-modifier-active')), findsNothing);
        await _save(tester, l);
        final group = (await store.load(
          demoMenuScope,
        )).modifiers.singleWhere((g) => g.name == 'Milk');
        expect(group.isActive, isFalse);
        expect(group.selectionType, optional ? 'multiple' : 'single');
        expect(group.minSelect, optional ? 0 : 1);
        expect(group.maxSelect, 1);
        expect(group.isRequired, !optional);
        expect(group.allowQuantity, isFalse);
        expect(group.maxQuantity, isNull);
      },
    );
  }

  testWidgets(
    'editing a name preserves stored limits and an unlimited quantity cap',
    (tester) async {
      final store = buildDemoMenuStore();
      await store.upsertModifier(
        scope: demoMenuScope,
        menuItemId: _item,
        id: _group,
        name: 'Milk',
        selectionType: 'multiple',
        isRequired: true,
        allowQuantity: true,
      );
      final l = await _open(
        tester,
        store,
        (context) => showModifierFormDialog(
          context,
          menuItemId: _item,
          id: _group,
          initialName: 'Milk',
          initialSelectionType: 'multiple',
          initialRequired: true,
          initialAllowQuantity: true,
        ),
      );
      final cap = tester.widget<TextField>(
        find.byKey(const Key('menu-modifier-max-quantity')),
      );
      expect(cap.controller!.text, isEmpty);
      await tester.enterText(
        find.byKey(const Key('menu-modifier-name')),
        'Extra milk',
      );
      await _save(tester, l);
      final group = (await store.load(demoMenuScope)).modifiers.single;
      expect(group.name, 'Extra milk');
      expect(group.isRequired, isTrue);
      expect(group.minSelect, 0);
      expect(group.allowQuantity, isTrue);
      expect(group.maxQuantity, isNull);
    },
  );

  testWidgets(
    'a new active minimum must fit available choices and the web limit',
    (tester) async {
      final store = buildDemoMenuStore();
      final l = await _open(
        tester,
        store,
        (context) => showModifierFormDialog(
          context,
          menuItemId: _item,
          id: _group,
          initialName: 'Extras',
          initialSelectionType: 'multiple',
          initialMaxSelect: 3,
        ),
      );
      for (final values in [('0', '0'), ('3', '3'), ('21', '')]) {
        await tester.enterText(
          find.byKey(const Key('menu-modifier-min')),
          values.$1,
        );
        await tester.enterText(
          find.byKey(const Key('menu-modifier-max')),
          values.$2,
        );
        await _save(tester, l);
        expect(
          find.byKey(const Key('menu-modifier-limit-warning')),
          findsOneWidget,
        );
        expect((await store.load(demoMenuScope)).modifiers.single.minSelect, 0);
      }
      await tester.enterText(find.byKey(const Key('menu-modifier-min')), '2');
      await _save(tester, l);
      final group = (await store.load(demoMenuScope)).modifiers.single;
      expect(group.minSelect, 2);
      expect(group.isRequired, isTrue);
    },
  );

  testWidgets('inactive groups need enabled choices before activation', (
    tester,
  ) async {
    final store = buildDemoMenuStore();
    await store.upsertModifier(
      scope: demoMenuScope,
      menuItemId: _item,
      id: 'g',
      name: 'Size',
      isActive: false,
    );
    final l = await _open(
      tester,
      store,
      (context) => showModifierFormDialog(
        context,
        menuItemId: _item,
        id: 'g',
        initialName: 'Size',
        initialActive: false,
      ),
    );
    await _tap(tester, 'menu-modifier-active');
    await _save(tester, l);
    expect(
      find.byKey(const Key('menu-modifier-limit-warning')),
      findsOneWidget,
    );
    expect(
      (await store.load(
        demoMenuScope,
      )).modifiers.singleWhere((g) => g.id == 'g').isActive,
      isFalse,
    );
  });

  testWidgets(
    'activation counts only choices available on the website and keeps legacy prices',
    (tester) async {
      final store = buildDemoMenuStore();
      await store.upsertModifier(
        scope: demoMenuScope,
        menuItemId: _item,
        id: 'saved-group',
        name: 'Extras',
        selectionType: 'multiple',
        minSelect: 2,
        isRequired: true,
        isActive: false,
      );
      for (final delta in [0, -100]) {
        await store.upsertModifierOption(
          scope: demoMenuScope,
          modifierId: 'saved-group',
          name: 'Option $delta',
          priceDeltaMinor: delta,
        );
      }
      final l = await _open(
        tester,
        store,
        (context) => showModifierFormDialog(
          context,
          menuItemId: _item,
          id: 'saved-group',
          initialName: 'Extras',
          initialSelectionType: 'multiple',
          initialRequired: true,
          initialMinSelect: 2,
          initialActive: false,
        ),
      );
      await _tap(tester, 'menu-modifier-active');
      await _save(tester, l);
      final after = await store.load(demoMenuScope);
      expect(
        after.modifiers.singleWhere((g) => g.id == 'saved-group').isActive,
        isFalse,
      );
      expect(
        find.byKey(const Key('menu-modifier-limit-warning')),
        findsOneWidget,
      );
      expect(
        after.optionsForModifier('saved-group').map((o) => o.priceDeltaMinor),
        unorderedEquals([0, -100]),
      );
    },
  );

  testWidgets(
    'option total converts exactly to a signed difference, with web warning',
    (tester) async {
      final store = buildDemoMenuStore();
      final l = await _open(
        tester,
        store,
        (context) => showPricedChildFormDialog(
          context,
          kind: PricedChildKind.option,
          parentId: _group,
          currencyCode: demoCurrencyCode,
          initialName: 'Smaller',
          initialDeltaMinor: 120,
        ),
        locale: 'ar',
      );
      await _tap(tester, 'menu-child-total-mode');
      final total = find.byKey(const Key('menu-child-total'));
      expect(tester.widget<TextField>(total).controller!.text, '5.70');
      await tester.enterText(total, '3.999');
      await _save(tester, l);
      expect(find.text(l.menuErrorAmount), findsOneWidget);
      await tester.enterText(total, '3.99');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menu-child-negative')), findsOneWidget);
      await _tap(tester, 'menu-child-delta-mode');
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('menu-child-delta')))
            .controller!
            .text,
        '-0.51',
      );
      await _tap(tester, 'menu-child-total-mode');
      await _save(tester, l);
      final option = (await store.load(
        demoMenuScope,
      )).modifierOptions.singleWhere((o) => o.name == 'Smaller');
      expect(option.priceDeltaMinor, -51);
    },
  );

  testWidgets(
    'size price uses the currency exponent and rejects negative totals',
    (tester) async {
      const scope = MenuScope(
        organizationId: demoOrganizationId,
        restaurantId: demoRestaurantId,
        branchId: demoBranchId,
        currencyCode: 'JOD',
      );
      final store = buildDemoMenuStore(scope: scope);
      final l = await _open(
        tester,
        store,
        (context) => showPricedChildFormDialog(
          context,
          kind: PricedChildKind.size,
          parentId: _item,
          currencyCode: 'JOD',
          initialName: 'XL',
        ),
        scope: scope,
      );
      await _tap(tester, 'menu-child-total-mode');
      final total = find.byKey(const Key('menu-child-total'));
      await tester.enterText(total, '-1.000');
      await _save(tester, l);
      expect(find.text(l.menuErrorNegativePrice), findsOneWidget);
      await tester.enterText(total, '1.001');
      await _save(tester, l);
      final size = (await store.load(
        scope,
      )).sizes.singleWhere((o) => o.name == 'XL');
      expect(size.priceDeltaMinor, 551);
    },
  );
}
