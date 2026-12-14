import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/tables/studio_canvas.dart';
import 'package:restoflow_dashboard/src/tables/studio_section.dart';
import 'package:restoflow_dashboard/src/tables/table_models.dart';
import 'package:restoflow_dashboard/src/tables/tables_repository.dart';
import 'package:restoflow_dashboard/src/tables/tables_screen.dart';
import 'package:restoflow_domain/restoflow_domain.dart' show StudioPlan;
import 'package:restoflow_l10n/restoflow_l10n.dart';

Future<TablesFloorSnapshot> read(InMemoryTablesStore repo) async =>
    (await repo.load()).fold((s) => s, (_) => throw StateError('load failed'));

Future<InMemoryTablesStore> launch(
  WidgetTester tester, {
  String locale = 'en',
  double width = 1300,
}) async {
  tester.view.physicalSize = Size(width, 950);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final repo = InMemoryTablesStore();
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(body: TablesScreen(repository: repo)),
    ),
  );
  await tester.pumpAndSettle();
  await open(tester);
  return repo;
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

Future<void> open(WidgetTester t) =>
    tap(t, find.byKey(const Key('studio-demo-section-1')));
Finder tab(int i) => find.byKey(Key('studio-tab-$i'));
Finder get save => find.byKey(const Key('studio-save'));
Finder get canvas => find.byKey(const Key('studio-canvas'));
StudioPlan current(WidgetTester t) =>
    t.widget<StudioCanvas>(find.byType(StudioCanvas)).plan;

void main() {
  testWidgets(
    'RTL physical drag, history, partition, save, reopen and revert only this room',
    (t) async {
      final store = await launch(t, locale: 'ar');
      final l = AppLocalizations.of(t.element(canvas));
      final before = current(t);
      final item = before.tables['demo-table-1']!;
      final scale = t.getSize(canvas).width / before.w;
      final p = t.getTopLeft(canvas) + Offset(item.x * scale, item.y * scale);
      await t.dragFrom(p, const Offset(35, 23));
      await t.pumpAndSettle();
      final moved = current(t).tables['demo-table-1']!;
      expect(moved.x, greaterThan(item.x));
      expect(moved.y, greaterThan(item.y));
      await tap(t, find.byTooltip(l.studioUndo));
      expect(current(t).tables['demo-table-1']!.x, item.x);
      await tap(t, find.byTooltip(l.studioRedo));
      expect(current(t).tables['demo-table-1']!.x, moved.x);
      await tap(t, tab(3));
      await tap(t, find.text(l.studioDraw));
      final origin = t.getTopLeft(canvas);
      await t.tapAt(origin + const Offset(20, 30));
      await t.pump();
      await t.tapAt(origin + const Offset(270, 31));
      await t.pumpAndSettle();
      expect(current(t).walls.length, before.walls.length + 1);
      expect(current(t).walls.last.v, 0);
      expect((await read(store)).sections.first.plan, isNull);
      final expected = current(t).toJson();
      await tap(t, save);
      final rooms = (await read(store)).sections;
      expect(rooms.first.plan?.toJson(), expected);
      expect(rooms.last.plan, isNull);
      expect(find.byType(StudioSection), findsOneWidget);
      await open(t);
      expect(current(t).toJson(), expected);
      await tap(t, find.text(l.studioLegacy));
      await tap(t, find.text(l.studioLegacy).last);
      expect((await read(store)).sections.first.plan, isNull);
    },
  );
  testWidgets('new real table stays assigned when its position is undone', (
    t,
  ) async {
    final store = await launch(t);
    final before = (await read(store)).tables;
    await tap(t, find.text('Add table'));
    await tap(t, find.byKey(const Key('studio-create')));
    final after = (await read(store)).tables;
    expect(after.length, before.length + 1);
    final id = after.last.id;
    expect(current(t).tables[id]?.parked, isFalse);
    await tap(t, find.byTooltip('Undo'));
    expect(current(t).tables[id]?.parked, isTrue);
    await tap(t, save);
    final result = await read(store);
    expect(result.tables.last.sectionId, result.sections.first.id);
    expect(result.sections.first.plan!.tables[id]!.parked, isTrue);
  });
  testWidgets('top save applies typed dimensions without a separate button', (
    t,
  ) async {
    final store = await launch(t);
    await tap(t, tab(3));
    final field = find.byKey(const Key('studio-measure-0'));
    await t.enterText(field, '1.99');
    await tap(t, save);
    expect((await read(store)).sections.first.plan, isNull);
    await t.enterText(field, '12.73');
    await tap(t, save);
    expect((await read(store)).sections.first.plan!.w, 1273);
  });
  testWidgets('second editor cannot overwrite a newer save', (t) async {
    final store = await launch(t);
    final l = AppLocalizations.of(t.element(canvas));
    await store.savePlan('demo-section-1', 0, const StudioPlan(floor: 5));
    await tap(t, save);
    expect(find.text(l.studioConflict), findsOneWidget);
    expect((await read(store)).sections.first.plan?.floor, 5);
    expect(canvas, findsOneWidget);
  });
  testWidgets('narrow Hebrew layout can access all panels', (t) async {
    await launch(t, locale: 'he', width: 375);
    for (final i in [1, 2, 3, 4, 0]) {
      await tap(t, tab(i));
      expect(t.takeException(), isNull);
    }
  });
}
