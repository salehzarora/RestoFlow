import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'menu_management_screen_test.dart' show pumpMenu;

void main() {
  const search = Key('menu-search');
  const bulk = Key('menu-bulk');
  const next = Key('menu-batch-continue');
  testWidgets(
    'Global search includes other categories, options, and survives editing',
    (tester) async {
      final store = buildDemoMenuStore();
      final result = await pumpMenu(tester, readSource: store, writer: store);
      Future<void> findTerm(String term) async {
        await tester.enterText(find.byKey(search), term);
        await tester.pumpAndSettle();
      }

      await findTerm('ICED Latte');
      expect(find.text('Iced Latte'), findsOneWidget);
      expect(find.byIcon(Icons.drag_indicator), findsNothing);
      await findTerm('Cold Drinks');
      expect(find.text('Iced Latte'), findsOneWidget);
      await findTerm('caramel');
      expect(find.text('Cappuccino'), findsOneWidget);
      await tester.tap(find.text('Cappuccino'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(result.l10n.menuCancelAction));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byKey(search)).controller!.text,
        'caramel',
      );
      await findTerm('');
      expect(find.text('Espresso'), findsWidgets);
    },
  );
  testWidgets(
    'Bulk edit does not write on review, keeps unselected rows unmodified',
    (tester) async {
      final store = buildDemoMenuStore();
      await pumpMenu(tester, readSource: store, writer: store);
      await tester.tap(find.byKey(bulk));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('menu-batch-amount')),
        '1.50',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('batch-item-espresso')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(next));
      await tester.pumpAndSettle();
      Future<int> price(String id) async => (await store.load(
        demoMenuScope,
      )).items.firstWhere((item) => item.id == id).basePriceMinor;
      expect(await price('item-espresso'), 350);
      await tester.tap(find.byKey(next));
      await tester.pumpAndSettle();
      expect(await price('item-espresso'), 500);
      expect(await price('item-cappuccino'), 450);
      expect(find.byKey(next), findsNothing);
    },
  );
  testWidgets(
    'Group library opens matching dishes and copy dialog without changing them',
    (tester) async {
      final store = buildDemoMenuStore();
      await pumpMenu(tester, readSource: store, writer: store);
      await tester.tap(find.byKey(const Key('menu-tab-library')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      expect(find.text('Cappuccino'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.copy_all_outlined));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('batch-item-cappuccino')), findsNothing);
      expect(find.byKey(const Key('batch-item-espresso')), findsOneWidget);
      expect((await store.load(demoMenuScope)).modifiers.length, 1);
    },
  );
  testWidgets(
    'Library rule editor previews optional single choice on selected copy only',
    (tester) async {
      final store = buildDemoMenuStore();
      await pumpMenu(tester, readSource: store, writer: store);
      await tester.tap(find.byKey(const Key('menu-tab-library')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit selection rules'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu-library-selection')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('menu-library-choice-optional')).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose items'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('batch-item-cappuccino')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(next));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(next));
      await tester.pumpAndSettle();
      final result = (await store.load(demoMenuScope)).modifiers.single;
      expect(result.selectionType, 'multiple');
      expect(result.maxSelect, 1);
      expect(result.minSelect, 0);
      expect(result.isRequired, isFalse);
      expect(result.allowQuantity, isFalse);
    },
  );
  for (final lang in ['ar', 'en', 'he']) {
    testWidgets('Phone search, stock, and review in $lang', (tester) async {
      final store = buildDemoMenuStore();
      await pumpMenu(
        tester,
        readSource: store,
        writer: store,
        locale: Locale(lang),
      );
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(search));
      await tester.enterText(find.byKey(search), 'caramel');
      await tester.pumpAndSettle();
      expect(find.text('Cappuccino'), findsOneWidget);
      expect(
        find.byKey(const Key('menu-quick-stock-item-cappuccino')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('menu-tab-review')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-tab-review')));
      await tester.pumpAndSettle();
      expect(find.text('Espresso'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
