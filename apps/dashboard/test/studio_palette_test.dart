import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/tables/studio_palette.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

Future<void> _show(
  WidgetTester tester,
  WidgetBuilder builder, {
  String locale = 'en',
  double width = 296,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(
            width: width,
            child: Builder(builder: builder),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Table styles preserve identity and position. Surface and seat choices are independent',
    (tester) async {
      var style = const StudioTable(x: 125, y: 80, rot: 1);
      await _show(
        tester,
        (_) => StatefulBuilder(
          builder: (context, refresh) => StudioFinish(
            style: style,
            seats: 6,
            onChange: (v) => refresh(() => style = v),
          ),
        ),
      );
      await _tap(tester, find.text('Oval'));
      await _tap(tester, find.text('Chairs'));
      await _tap(tester, find.text('Armchair'));
      await _tap(tester, find.byTooltip('#962F52'));
      expect(style.leather, 0x962f52);
      await _tap(tester, find.text('Material'));
      await _tap(tester, find.text('Black marble'));
      expect(style.m, 7);
      await _tap(tester, find.text('Custom colour'));
      await tester.enterText(find.byType(TextField), '#19A06D');
      await tester.pump();
      await _tap(tester, find.text('Apply'));
      expect(style.tint, 0x19a06d);
      await _tap(tester, find.text('Automatic'));
      expect(
        style.toJson(),
        const StudioTable(
          x: 125,
          y: 80,
          rot: 1,
          a: 5,
          m: 7,
          chair: 3,
          leather: 0x962f52,
        ).toJson(),
      );
      await _tap(tester, find.text('Chairs'));
      await _tap(tester, find.text('Automatic'));
      expect(style.leather, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Both tabs expose all 31 fixture IDs and custom signs round trip',
    (tester) async {
      final added = <int>[];
      var selected = const StudioObject(k: 14, x: 350, y: 100);
      for (final lighting in [false, true]) {
        await _show(
          tester,
          (_) => StudioFixtures(
            plan: const StudioPlan(),
            lighting: lighting,
            selected: selected,
            onAdd: added.add,
            onChange: (v) => selected = v,
          ),
        );
        final l = AppLocalizations.of(
          tester.element(find.byType(StudioFixtures)),
        );
        final names = l.studioObjects.split('|');
        for (final group in lighting ? [''] : l.studioGroups.split('|')) {
          if (!lighting) await _tap(tester, find.text(group));
          for (var i = 0; i < names.length; i++) {
            final choice = find.byKey(ValueKey('studio-fixture-$i'));
            if (choice.evaluate().isNotEmpty) {
              await _tap(tester, choice);
            }
          }
        }
        if (!lighting) {
          await _tap(tester, find.text('Item name'));
          await tester.enterText(find.byType(TextField), 'Pickup');
          await tester.pump();
          await _tap(tester, find.text('Apply'));
          expect(selected.label, 'Pickup');
          expect((selected.x, selected.y), (350, 100));
        }
      }
      expect(added, unorderedEquals(List.generate(31, (i) => i)));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Window controls follow clockwise edges with inward orientation and light settings',
    (tester) async {
      var selected = const StudioObject(k: 10, x: 300, y: 9);
      await _show(
        tester,
        (_) => StatefulBuilder(
          builder: (context, refresh) => StudioFixtures(
            plan: const StudioPlan(w: 600, h: 400),
            lighting: true,
            selected: selected,
            onAdd: (_) {},
            onChange: (v) => refresh(() => selected = v),
          ),
        ),
      );
      await _tap(tester, find.byType(DropdownButton<int>));
      await _tap(tester, find.textContaining('Wall 2').last);
      expect((selected.x, selected.y, selected.rot), (591, 200, 1));
      expect(find.byType(Slider), findsNWidgets(5));
      tester.widget<Slider>(find.byType(Slider).at(1)).onChanged!(100);
      await tester.pumpAndSettle();
      expect((selected.x, selected.y), (591, 267));
      await _tap(tester, find.text('Warm'));
      expect(selected.tone, 1);
      tester.widget<Slider>(find.byType(Slider).at(2)).onChanged!(37);
      expect(selected.power, 37);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Floor and editor thumbnails fit narrow RTL and LTR inspectors', (
    tester,
  ) async {
    for (final locale in ['ar', 'he', 'en']) {
      var floor = -1;
      await _show(
        tester,
        (context) => Column(
          children: [
            StudioFloors(plan: const StudioPlan(), onChange: (v) => floor = v),
            StudioFinish(
              style: const StudioTable(),
              seats: 4,
              onChange: (_) {},
            ),
            StudioFixtures(
              plan: const StudioPlan(),
              lighting: true,
              selected: const StudioObject(k: 7),
              onAdd: (_) {},
              onChange: (_) {},
            ),
          ],
        ),
        locale: locale,
        width: 244,
      );
      final l = AppLocalizations.of(tester.element(find.byType(StudioFloors)));
      final names = l.studioFloors.split('|');
      for (final name in names) {
        expect(find.text(name), findsOneWidget);
      }
      await _tap(tester, find.text(names.last));
      expect(floor, 11);
      expect(tester.takeException(), isNull);
    }
  });
}
